#include "selection_capture.h"

#include <UIAutomation.h>
#include <wrl/client.h>

#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <mutex>
#include <thread>
#include <utility>
#include <vector>

using Microsoft::WRL::ComPtr;

namespace {

constexpr size_t kMaxChars = 2000;
// Above this the clipboard is not saved, and no simulated copy is made.
constexpr size_t kMaxClipboardBytes = 64 * 1024 * 1024;
constexpr int kUiaTimeoutMs = 150;
constexpr int kCopyTimeoutMs = 500;
// Virtual key with no assignment, used to break Alt menu activation and to
// own the last input event (spike S1).
constexpr WORD kUnassignedKey = 0xE8;

LARGE_INTEGER Now() {
  LARGE_INTEGER n;
  QueryPerformanceCounter(&n);
  return n;
}

double MsBetween(LARGE_INTEGER a, LARGE_INTEGER b) {
  static LARGE_INTEGER f = [] {
    LARGE_INTEGER x;
    QueryPerformanceFrequency(&x);
    return x;
  }();
  return (b.QuadPart - a.QuadPart) * 1000.0 / f.QuadPart;
}

std::wstring Trimmed(std::wstring s) {
  if (s.size() > kMaxChars) s.resize(kMaxChars);
  return s;
}

// --- UI Automation ------------------------------------------------------------

// One worker thread owns the UI Automation client, so a target app that does
// not answer cannot block the window thread: the caller waits at most
// kUiaTimeoutMs and then falls back.
class UiaWorker {
 public:
  UiaWorker() : thread_([this] { Run(); }) {}

  ~UiaWorker() {
    {
      std::lock_guard<std::mutex> lock(mutex_);
      stop_ = true;
    }
    cv_.notify_all();
    if (thread_.joinable()) {
      // A hung UI Automation call cannot be cancelled; do not wait for it.
      if (busy_) {
        thread_.detach();
      } else {
        thread_.join();
      }
    }
  }

  // Selected text of the focused element, or nothing when there is none or
  // the worker did not answer in time.
  bool Selection(std::wstring* out) {
    std::unique_lock<std::mutex> lock(mutex_);
    if (busy_) return false;  // A previous request is still stuck.
    request_ = true;
    done_ = false;
    busy_ = true;
    cv_.notify_all();
    if (!cv_.wait_for(lock, std::chrono::milliseconds(kUiaTimeoutMs),
                      [this] { return done_; })) {
      return false;  // Stays busy until the worker returns.
    }
    *out = std::move(result_);
    result_.clear();
    return !out->empty();
  }

 private:
  void Run() {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    ComPtr<IUIAutomation> uia;
    CoCreateInstance(__uuidof(CUIAutomation), nullptr, CLSCTX_INPROC_SERVER,
                     IID_PPV_ARGS(&uia));
    for (;;) {
      {
        std::unique_lock<std::mutex> lock(mutex_);
        cv_.wait(lock, [this] { return stop_ || request_; });
        if (stop_) break;
        request_ = false;
      }
      std::wstring text = uia ? Read(uia.Get()) : std::wstring();
      {
        std::lock_guard<std::mutex> lock(mutex_);
        result_ = std::move(text);
        done_ = true;
        busy_ = false;
      }
      cv_.notify_all();
    }
    uia.Reset();
    CoUninitialize();
  }

  static std::wstring Read(IUIAutomation* uia) {
    ComPtr<IUIAutomationElement> focused;
    if (FAILED(uia->GetFocusedElement(&focused)) || !focused) return {};
    ComPtr<IUIAutomationTextPattern> pattern;
    if (FAILED(focused->GetCurrentPatternAs(UIA_TextPatternId,
                                            IID_PPV_ARGS(&pattern))) ||
        !pattern) {
      return {};
    }
    ComPtr<IUIAutomationTextRangeArray> ranges;
    if (FAILED(pattern->GetSelection(&ranges)) || !ranges) return {};
    int count = 0;
    ranges->get_Length(&count);
    std::wstring text;
    for (int i = 0; i < count && text.size() < kMaxChars; ++i) {
      ComPtr<IUIAutomationTextRange> range;
      if (FAILED(ranges->GetElement(i, &range)) || !range) continue;
      BSTR b = nullptr;
      if (SUCCEEDED(range->GetText(static_cast<int>(kMaxChars), &b)) && b) {
        if (!text.empty()) text += L' ';
        text.append(b, SysStringLen(b));
        SysFreeString(b);
      }
    }
    return text;
  }

  std::mutex mutex_;
  std::condition_variable cv_;
  bool stop_ = false;
  bool request_ = false;
  bool done_ = false;
  bool busy_ = false;
  std::wstring result_;
  std::thread thread_;
};

UiaWorker* g_uia = nullptr;

// --- Clipboard ------------------------------------------------------------------

// The window that owns the clipboard after a restore. It runs on its own
// thread: when the next app copies, Windows sends the owner
// WM_DESTROYCLIPBOARD and waits for it. Owned by the busy window thread,
// that wait blocked Notepad's copy for the whole capture timeout and every
// second capture failed.
class ClipboardOwner {
 public:
  ClipboardOwner() {
    HANDLE ready = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    thread_ = std::thread([this, ready] {
      WNDCLASSW wc{};
      wc.lpfnWndProc = DefWindowProcW;
      wc.hInstance = GetModuleHandle(nullptr);
      wc.lpszClassName = L"QuickLookupClipboardOwner";
      RegisterClassW(&wc);
      hwnd_ = CreateWindowExW(0, wc.lpszClassName, L"", 0, 0, 0, 0, 0,
                              HWND_MESSAGE, nullptr, wc.hInstance, nullptr);
      SetEvent(ready);
      MSG msg;
      while (GetMessageW(&msg, nullptr, 0, 0) > 0) {
        DispatchMessageW(&msg);
      }
    });
    WaitForSingleObject(ready, 2000);
    CloseHandle(ready);
  }

  ~ClipboardOwner() {
    if (hwnd_) PostMessageW(hwnd_, WM_QUIT, 0, 0);
    if (thread_.joinable()) thread_.join();
  }

  HWND hwnd() const { return hwnd_; }

 private:
  HWND hwnd_ = nullptr;
  std::thread thread_;
};

ClipboardOwner* g_owner = nullptr;

// The app that just copied can keep the clipboard open for a while (Notepad,
// Edge), so opening is retried for up to [timeout_ms].
bool OpenClipboardRetry(HWND owner, int timeout_ms = 500) {
  for (int waited = 0; waited <= timeout_ms; waited += 5) {
    if (OpenClipboard(owner)) return true;
    Sleep(5);
  }
  return false;
}

// Formats whose data is a GDI handle or a private handle, not an HGLOBAL.
// Their HGLOBAL equivalents (CF_DIB for CF_BITMAP) are synthesized by Windows
// and saved instead.
bool IsHandleFormat(UINT f) {
  switch (f) {
    case CF_BITMAP:
    case CF_METAFILEPICT:
    case CF_PALETTE:
    case CF_ENHMETAFILE:
    case CF_OWNERDISPLAY:
    case CF_DSPBITMAP:
    case CF_DSPMETAFILEPICT:
    case CF_DSPENHMETAFILE:
      return true;
  }
  return (f >= CF_PRIVATEFIRST && f <= CF_PRIVATELAST) ||
         (f >= CF_GDIOBJFIRST && f <= CF_GDIOBJLAST);
}

struct SavedClipboard {
  std::vector<std::pair<UINT, std::vector<uint8_t>>> items;
  // Every format was saved; restoring gives back what the user had.
  bool complete = true;
};

SavedClipboard SaveClipboard(HWND owner) {
  SavedClipboard saved;
  if (!OpenClipboardRetry(owner)) {
    saved.complete = false;
    return saved;
  }
  size_t total = 0;
  bool hasDib = IsClipboardFormatAvailable(CF_DIB) != 0;
  for (UINT f = EnumClipboardFormats(0); f != 0; f = EnumClipboardFormats(f)) {
    if (IsHandleFormat(f)) {
      // A bitmap is covered by its CF_DIB; a metafile alone is not.
      if (!(f == CF_BITMAP && hasDib) && f != CF_PALETTE &&
          f != CF_OWNERDISPLAY) {
        saved.complete = false;
      }
      continue;
    }
    HANDLE h = GetClipboardData(f);
    if (!h) {
      // Present without data (for example the "EnterpriseDataProtectionId"
      // marker that Notepad sets); keep the format, empty.
      saved.items.emplace_back(f, std::vector<uint8_t>());
      continue;
    }
    SIZE_T size = GlobalSize(h);
    void* p = GlobalLock(h);
    if (!p) {
      saved.complete = false;
      continue;
    }
    total += size;
    if (total > kMaxClipboardBytes) {
      GlobalUnlock(h);
      saved.complete = false;
      break;
    }
    const uint8_t* bytes = static_cast<const uint8_t*>(p);
    saved.items.emplace_back(f, std::vector<uint8_t>(bytes, bytes + size));
    GlobalUnlock(h);
  }
  CloseClipboard();
  return saved;
}

void PutHidden(UINT format, const void* data, size_t size) {
  HGLOBAL g = GlobalAlloc(GMEM_MOVEABLE, size == 0 ? 1 : size);
  if (!g) return;
  if (size > 0) {
    memcpy(GlobalLock(g), data, size);
    GlobalUnlock(g);
  }
  if (!SetClipboardData(format, g)) GlobalFree(g);
}

// Puts the saved formats back. The restored copy is marked so that clipboard
// history and cloud clipboard do not record it a second time.
bool RestoreClipboard(HWND owner, const SavedClipboard& saved) {
  if (!OpenClipboardRetry(owner, 2000)) return false;
  EmptyClipboard();
  for (const auto& [format, bytes] : saved.items) {
    PutHidden(format, bytes.data(), bytes.size());
  }
  static const UINT exclude =
      RegisterClipboardFormatW(L"ExcludeClipboardContentFromMonitorProcessing");
  static const UINT history =
      RegisterClipboardFormatW(L"CanIncludeInClipboardHistory");
  static const UINT cloud =
      RegisterClipboardFormatW(L"CanUploadToCloudClipboard");
  const DWORD zero = 0;
  if (!saved.items.empty()) {
    PutHidden(exclude, &zero, sizeof(zero));
    PutHidden(history, &zero, sizeof(zero));
    PutHidden(cloud, &zero, sizeof(zero));
  }
  CloseClipboard();
  return true;
}

bool ClipboardText(HWND owner, std::wstring* out) {
  if (!OpenClipboardRetry(owner)) return false;
  HANDLE h = GetClipboardData(CF_UNICODETEXT);
  if (h) {
    const wchar_t* p = static_cast<const wchar_t*>(GlobalLock(h));
    if (p) {
      *out = Trimmed(p);
      GlobalUnlock(h);
    }
  }
  CloseClipboard();
  return !out->empty();
}

// --- Input -----------------------------------------------------------------------

void Key(WORD vk, bool up) {
  INPUT in{};
  in.type = INPUT_KEYBOARD;
  in.ki.wVk = vk;
  in.ki.wScan = static_cast<WORD>(MapVirtualKey(vk, MAPVK_VK_TO_VSC));
  in.ki.dwFlags = up ? KEYEVENTF_KEYUP : 0;
  SendInput(1, &in, sizeof(INPUT));
}

// Releases the hotkey's modifiers so the target app sees a plain Ctrl+C.
void ReleaseModifiers() {
  if (GetAsyncKeyState(VK_MENU) & 0x8000) {
    // RegisterHotKey swallowed the key, so the target saw Alt alone and
    // would open its menu on Alt up (spike S1).
    Key(kUnassignedKey, false);
    Key(kUnassignedKey, true);
  }
  for (WORD vk : {static_cast<WORD>(VK_MENU), static_cast<WORD>(VK_SHIFT),
                  static_cast<WORD>(VK_LWIN), static_cast<WORD>(VK_RWIN),
                  static_cast<WORD>(VK_CONTROL)}) {
    if (GetAsyncKeyState(vk) & 0x8000) Key(vk, true);
  }
}

// Simulated copy with the clipboard saved and put back before returning.
bool CopySelection(HWND owner, std::wstring* out, bool* skipped,
                   bool* restored) {
  SavedClipboard saved = SaveClipboard(owner);
  if (!saved.complete) {
    // Copying now could lose part of what the user copied (R-24).
    *skipped = true;
    return false;
  }
  DWORD before = GetClipboardSequenceNumber();
  ReleaseModifiers();
  Sleep(30);
  Key(VK_CONTROL, false);
  Key('C', false);
  Key('C', true);
  Key(VK_CONTROL, true);
  for (int waited = 0; waited < kCopyTimeoutMs; waited += 5) {
    if (GetClipboardSequenceNumber() != before) break;
    Sleep(5);
  }
  if (GetClipboardSequenceNumber() == before) return false;
  // Some apps write the clipboard in several steps: wait until it has not
  // changed for 30 ms (at most 300 ms more).
  DWORD seen = GetClipboardSequenceNumber();
  for (int quiet = 0, waited = 0; quiet < 30 && waited < 300; waited += 5) {
    Sleep(5);
    DWORD now = GetClipboardSequenceNumber();
    quiet = now == seen ? quiet + 5 : 0;
    seen = now;
  }
  ClipboardText(owner, out);
  *restored = RestoreClipboard(owner, saved);
  return !out->empty();
}

bool IsElevated(HANDLE process) {
  HANDLE token = nullptr;
  if (!OpenProcessToken(process, TOKEN_QUERY, &token)) return false;
  TOKEN_ELEVATION e{};
  DWORD size = 0;
  bool elevated = GetTokenInformation(token, TokenElevation, &e, sizeof(e),
                                      &size) &&
                  e.TokenIsElevated;
  CloseHandle(token);
  return elevated;
}

bool ForegroundIsElevated() {
  static const bool self = IsElevated(GetCurrentProcess());
  if (self) return false;
  HWND fg = GetForegroundWindow();
  DWORD pid = 0;
  GetWindowThreadProcessId(fg, &pid);
  if (pid == 0) return false;
  HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!p) return false;
  bool elevated = IsElevated(p);
  CloseHandle(p);
  return elevated;
}

}  // namespace

std::string Utf8(const std::wstring& w) {
  if (w.empty()) return {};
  int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()),
                              nullptr, 0, nullptr, nullptr);
  std::string s(n, 0);
  WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()),
                      s.data(), n, nullptr, nullptr);
  return s;
}

std::wstring Wide(const std::string& s) {
  if (s.empty()) return {};
  int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()),
                              nullptr, 0);
  std::wstring w(n, 0);
  MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()),
                      w.data(), n);
  return w;
}

CaptureResult CaptureSelection(HWND own_window, CaptureMethod method) {
  LARGE_INTEGER t0 = Now();
  if (!g_owner) g_owner = new ClipboardOwner();
  if (g_owner->hwnd()) own_window = g_owner->hwnd();
  CaptureResult r;
  r.elevated_target = ForegroundIsElevated();
  bool uia = method == CaptureMethod::kAuto || method == CaptureMethod::kUiaOnly;
  bool copy =
      method == CaptureMethod::kAuto || method == CaptureMethod::kCopyOnly;
  if (r.elevated_target) uia = copy = false;
  if (uia) {
    if (!g_uia) g_uia = new UiaWorker();
    std::wstring text;
    if (g_uia->Selection(&text)) {
      r.text = Trimmed(text);
      r.source = CaptureSource::kUia;
    }
  }
  if (r.source == CaptureSource::kNone && copy) {
    std::wstring text;
    if (CopySelection(own_window, &text, &r.copy_skipped,
                      &r.clipboard_restored)) {
      r.text = std::move(text);
      r.source = CaptureSource::kCopy;
    }
  }
  if (r.source == CaptureSource::kNone) {
    std::wstring text;
    if (ClipboardText(own_window, &text)) {
      r.text = std::move(text);
      r.source = CaptureSource::kClipboard;
    }
  }
  r.ms = MsBetween(t0, Now());
  return r;
}

void ShutdownSelectionCapture() {
  delete g_uia;
  g_uia = nullptr;
  delete g_owner;
  g_owner = nullptr;
}
