// Spike S1: one Flutter window used as a lookup popup.
//  - created hidden as a tool window (no taskbar button), topmost, no caption
//  - global hotkey Ctrl+Alt+D (RegisterHotKey)
//  - selection capture by simulated Ctrl+C with clipboard text restore
//  - shown at the cursor; Esc or click-away hides it; Esc returns focus
#include "flutter_window.h"

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <cstdio>
#include <fstream>
#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"

namespace {

constexpr int kHotkeyId = 1;
constexpr int kPopupWidthDip = 380;
constexpr int kPopupHeightDip = 250;

LARGE_INTEGER g_freq = [] {
  LARGE_INTEGER f;
  QueryPerformanceFrequency(&f);
  return f;
}();
LARGE_INTEGER g_t0{};    // QPC at the hotkey message
HWND g_prev = nullptr;   // foreground window before the popup
int g_seq = 0;
bool g_visible = false;
// QL_VARIANT: unset/"hide" = SW_HIDE; "warm" = keep the window shown but parked
// off-screen, move it on at the hotkey; "prerender" = warm, and move it on only
// after Flutter has painted the content.
int g_variant = 1;  // warm by default (spike S1 result)
bool g_pending = false;
int g_x = 0, g_y = 0, g_w = 0, g_h = 0;
constexpr int kParkX = -32000;

LARGE_INTEGER Now() {
  LARGE_INTEGER n;
  QueryPerformanceCounter(&n);
  return n;
}

double MsSince(LARGE_INTEGER t) {
  return (Now().QuadPart - t.QuadPart) * 1000.0 / g_freq.QuadPart;
}

std::string Utf8(const std::wstring& w) {
  if (w.empty()) return {};
  int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0,
                              nullptr, nullptr);
  std::string s(n, 0);
  WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), s.data(), n, nullptr,
                      nullptr);
  return s;
}

void Log(const std::string& s) {
  char tmp[MAX_PATH];
  GetTempPathA(MAX_PATH, tmp);
  std::ofstream f(std::string(tmp) + "ql_popup_spike.log", std::ios::app);
  SYSTEMTIME st;
  GetLocalTime(&st);
  char ts[32];
  sprintf_s(ts, "%02d:%02d:%02d.%03d ", st.wHour, st.wMinute, st.wSecond,
            st.wMilliseconds);
  f << ts << "native " << s << "\n";
}

bool ReadClipboardText(std::wstring* out, bool* hadOtherFormats) {
  *hadOtherFormats = false;
  for (int i = 0; i < 10; ++i) {
    if (OpenClipboard(nullptr)) break;
    Sleep(5);
    if (i == 9) return false;
  }
  HANDLE h = GetClipboardData(CF_UNICODETEXT);
  if (h) {
    const wchar_t* p = static_cast<const wchar_t*>(GlobalLock(h));
    if (p) {
      *out = p;
      GlobalUnlock(h);
    }
  } else if (CountClipboardFormats() > 0) {
    *hadOtherFormats = true;
  }
  CloseClipboard();
  return true;
}

void WriteClipboardText(const std::wstring& text) {
  for (int i = 0; i < 10; ++i) {
    if (OpenClipboard(nullptr)) break;
    Sleep(5);
    if (i == 9) return;
  }
  EmptyClipboard();
  if (!text.empty()) {
    size_t bytes = (text.size() + 1) * sizeof(wchar_t);
    HGLOBAL g = GlobalAlloc(GMEM_MOVEABLE, bytes);
    if (g) {
      memcpy(GlobalLock(g), text.c_str(), bytes);
      GlobalUnlock(g);
      SetClipboardData(CF_UNICODETEXT, g);
    }
  }
  CloseClipboard();
}

UINT g_sent = 0, g_failed = 0;
void KeyEvent(WORD vk, bool up) {
  INPUT in{};
  in.type = INPUT_KEYBOARD;
  in.ki.wVk = vk;
  in.ki.wScan = (WORD)MapVirtualKey(vk, MAPVK_VK_TO_VSC);
  in.ki.dwFlags = up ? KEYEVENTF_KEYUP : 0;
  UINT n = SendInput(1, &in, sizeof(INPUT));
  g_sent += n;
  if (n == 0) ++g_failed;
}

// Simulated copy. The hotkey modifiers are still held, so release them first.
std::wstring CaptureSelection(bool* ok) {
  *ok = false;
  std::wstring prev;
  bool other = false;
  ReadClipboardText(&prev, &other);
  DWORD seq0 = GetClipboardSequenceNumber();
  g_sent = g_failed = 0;
  {
    char d[240];
    HWND fg = GetForegroundWindow();
    wchar_t title[80] = {0};
    GetWindowTextW(fg, title, 80);
    sprintf_s(d, "capture start: fg=%p title=%s alt=%d ctrl=%d d=%d", (void*)fg,
              Utf8(title).c_str(), (GetAsyncKeyState(VK_MENU) & 0x8000) != 0,
              (GetAsyncKeyState(VK_CONTROL) & 0x8000) != 0,
              (GetAsyncKeyState(0x44) & 0x8000) != 0);
    Log(d);
  }
  // The hotkey swallowed "D", so the foreground app saw only Alt down and would
  // treat the coming Alt up as a menu activation. Insert an unassigned key.
  if (GetAsyncKeyState(VK_MENU) & 0x8000) {
    KeyEvent(0xE8, false);
    KeyEvent(0xE8, true);
  }
  for (WORD vk : {(WORD)VK_MENU, (WORD)VK_CONTROL, (WORD)'D'}) {
    if (GetAsyncKeyState(vk) & 0x8000) KeyEvent(vk, true);
  }
  Sleep(30);
  KeyEvent(VK_CONTROL, false);
  KeyEvent('C', false);
  KeyEvent('C', true);
  KeyEvent(VK_CONTROL, true);
  for (int i = 0; i < 60; ++i) {  // up to 300 ms
    if (GetClipboardSequenceNumber() != seq0) break;
    Sleep(5);
  }
  std::wstring text;
  bool changed = GetClipboardSequenceNumber() != seq0;
  {
    char d[120];
    sprintf_s(d, "capture end: sent=%u failed=%u clipboardChanged=%d", g_sent,
              g_failed, changed ? 1 : 0);
    Log(d);
  }
  if (changed) {
    bool other2 = false;
    ReadClipboardText(&text, &other2);
    *ok = !text.empty();
    if (!other) WriteClipboardText(prev);  // restore text only
  }
  if (other) Log("clipboard held non-text formats; they were not restored");
  return text;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }
  HWND hwnd = GetHandle();
  SetWindowLongPtr(hwnd, GWL_STYLE, WS_POPUP | WS_CLIPCHILDREN);
  SetWindowLongPtr(hwnd, GWL_EXSTYLE, WS_EX_TOOLWINDOW | WS_EX_TOPMOST);
  UINT dpi = GetDpiForWindow(hwnd);
  int w = kPopupWidthDip * dpi / 96, h = kPopupHeightDip * dpi / 96;
  SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, w, h,
               SWP_FRAMECHANGED | SWP_NOACTIVATE | SWP_NOMOVE);

  RECT frame = GetClientArea();
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "ql/popup",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "painted") {
          const auto* m = std::get_if<flutter::EncodableMap>(call.arguments());
          std::string stage = "?";
          int seq = -1;
          if (m) {
            auto s = m->find(flutter::EncodableValue("stage"));
            if (s != m->end()) stage = std::get<std::string>(s->second);
            auto q = m->find(flutter::EncodableValue("seq"));
            if (q != m->end()) seq = std::get<int>(q->second);
          }
          if (seq == g_seq) {
            char b[160];
            sprintf_s(b, "seq %d stage %s at %.1f ms after hotkey", seq,
                      stage.c_str(), MsSince(g_t0));
            Log(b);
            if (stage == "content" && g_pending) {
              g_pending = false;
              PlacePopup();
            }
          }
          result->Success();
        } else if (call.method_name() == "dismiss") {
          HidePopup(true);
          result->Success();
        } else if (call.method_name() == "log") {
          const auto* s = std::get_if<std::string>(call.arguments());
          if (s) Log("dart " + *s);
          result->Success();
        } else {
          result->NotImplemented();
        }
      });

  // Do not show the window when the first frame is ready: it is a popup.
  flutter_controller_->engine()->SetNextFrameCallback([]() {});
  flutter_controller_->ForceRedraw();

  {
    char v[32] = {0};
    if (GetEnvironmentVariableA("QL_VARIANT", v, sizeof(v)) > 0) {
      std::string s(v);
      g_variant = s == "hide" ? 0 : s == "prerender" ? 2 : 1;
    }
    Log("variant " + std::to_string(g_variant));
    if (g_variant > 0) {
      SetWindowPos(hwnd, HWND_TOPMOST, kParkX, kParkX, w, h,
                   SWP_SHOWWINDOW | SWP_NOACTIVATE);
    }
  }
  if (!RegisterHotKey(hwnd, kHotkeyId, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT,
                      'D')) {
    Log("RegisterHotKey failed, error " + std::to_string(GetLastError()));
  } else {
    Log("hotkey Ctrl+Alt+D registered");
  }
  return true;
}

void FlutterWindow::OnDestroy() {
  UnregisterHotKey(GetHandle(), kHotkeyId);
  channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }
  Win32Window::OnDestroy();
}

void FlutterWindow::HidePopup(bool restoreFocus) {
  HWND hwnd = GetHandle();
  if (!g_visible) return;
  g_visible = false;
  g_pending = false;
  if (g_variant > 0) {
    SetWindowPos(hwnd, HWND_TOPMOST, kParkX, kParkX, 0, 0,
                 SWP_NOSIZE | SWP_NOACTIVATE);
  } else {
    ShowWindow(hwnd, SW_HIDE);
  }
  if (restoreFocus && g_prev && IsWindow(g_prev)) {
    SetForegroundWindow(g_prev);
  }
  Log(restoreFocus ? "hidden, focus returned to previous window"
                   : "hidden by click-away");
  channel_->InvokeMethod("hidden", nullptr);
}

void FlutterWindow::PlacePopup() {
  HWND hwnd = GetHandle();
  SetWindowPos(hwnd, HWND_TOPMOST, g_x, g_y, g_w, g_h,
               g_variant > 0 ? 0 : SWP_SHOWWINDOW);
  g_visible = true;
  // Taking the foreground can be refused right after another app handled the
  // key. Attaching to the foreground thread's input queue makes it reliable.
  // (AttachThreadInput was tried and rejected: the popup lost focus again
  // right after detaching.) Retry a few times and verify.
  int tries = 0;
  while (tries < 4) {
    SetForegroundWindow(hwnd);
    if (GetForegroundWindow() == hwnd) break;
    ++tries;
    // Make this process the source of the last input event, which the
    // foreground-lock rules accept. 0xE8 is an unassigned virtual key.
    KeyEvent(0xE8, false);
    KeyEvent(0xE8, true);
    Sleep(8);
  }
  bool focused = GetForegroundWindow() == hwnd;
  if (tries > 0) {
    char t[80];
    sprintf_s(t, "foreground needed %d retries, focused=%d", tries, focused ? 1 : 0);
    Log(t);
  }
  char b[160];
  sprintf_s(b, "seq %d placed at %.1f ms; focused=%d", g_seq, MsSince(g_t0),
            focused ? 1 : 0);
  Log(b);
}

void FlutterWindow::OnHotkey() {
  g_t0 = Now();
  g_prev = GetForegroundWindow();
  HWND hwnd = GetHandle();
  if (g_visible) {  // pressing the hotkey again behaves like a new lookup
    g_visible = false;
  }
  bool ok = false;
  std::wstring text = CaptureSelection(&ok);
  double capMs = MsSince(g_t0);

  POINT pt;
  GetCursorPos(&pt);
  HMONITOR mon = MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST);
  MONITORINFO mi{sizeof(mi)};
  GetMonitorInfo(mon, &mi);
  UINT dpi = GetDpiForWindow(hwnd);
  int w = kPopupWidthDip * dpi / 96, h = kPopupHeightDip * dpi / 96;
  int x = pt.x + 12, y = pt.y + 18;
  if (x + w > mi.rcWork.right) x = mi.rcWork.right - w;
  if (y + h > mi.rcWork.bottom) y = pt.y - h - 8;
  if (x < mi.rcWork.left) x = mi.rcWork.left;
  if (y < mi.rcWork.top) y = mi.rcWork.top;

  ++g_seq;
  g_x = x; g_y = y; g_w = w; g_h = h;
  {
    char b[200];
    sprintf_s(b, "seq %d capture ok=%d %.1f ms; text=%s", g_seq, ok ? 1 : 0,
              capMs, Utf8(text.substr(0, 40)).c_str());
    Log(b);
  }
  if (g_variant == 2) {
    g_pending = true;  // placed when Flutter reports the content painted
  } else {
    PlacePopup();
  }

  flutter::EncodableMap args;
  args[flutter::EncodableValue("text")] = flutter::EncodableValue(Utf8(text));
  args[flutter::EncodableValue("seq")] = flutter::EncodableValue(g_seq);
  channel_->InvokeMethod("lookup", std::make_unique<flutter::EncodableValue>(args));
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_HOTKEY:
      if (wparam == kHotkeyId) OnHotkey();
      return 0;
    case WM_ACTIVATE:
      if (LOWORD(wparam) == WA_INACTIVE && g_visible) {
        HidePopup(false);
      }
      break;
    case WM_CLOSE:  // Alt+F4 must hide, not quit, in the real product
      break;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
