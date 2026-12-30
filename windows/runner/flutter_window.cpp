#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <ShellScalingApi.h>

#include <algorithm>
#include <cstdio>
#include <fstream>
#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"
#include "startup.h"

namespace {

using flutter::EncodableMap;
using flutter::EncodableValue;

constexpr int kHotkeyId = 1;
constexpr UINT kTrayMessage = WM_APP + 1;
constexpr int kPopupWidthDip = 420;
constexpr int kPopupHeightDip = 340;
// Off-screen position of the resident window. It stays shown there so the
// next popup needs no new surface (spike S1, warm variant).
constexpr int kPark = -32000;
constexpr WORD kUnassignedKey = 0xE8;

enum TrayCommand : UINT { kTrayOpen = 1, kTrayClipboard, kTraySettings, kTrayQuit };

LARGE_INTEGER Now() {
  LARGE_INTEGER n;
  QueryPerformanceCounter(&n);
  return n;
}

double MsSince(LARGE_INTEGER t) {
  static LARGE_INTEGER f = [] {
    LARGE_INTEGER x;
    QueryPerformanceFrequency(&x);
    return x;
  }();
  return (Now().QuadPart - t.QuadPart) * 1000.0 / f.QuadPart;
}

// Wall-clock microseconds since 1970, comparable with Dart's DateTime.now().
int64_t UnixMicros() {
  FILETIME ft;
  GetSystemTimePreciseAsFileTime(&ft);
  ULARGE_INTEGER u;
  u.LowPart = ft.dwLowDateTime;
  u.HighPart = ft.dwHighDateTime;
  return static_cast<int64_t>((u.QuadPart - 116444736000000000ULL) / 10);
}

const EncodableValue* Field(const EncodableMap& m, const char* key) {
  auto it = m.find(EncodableValue(key));
  return it == m.end() ? nullptr : &it->second;
}

int IntField(const EncodableMap& m, const char* key, int fallback) {
  const EncodableValue* v = Field(m, key);
  if (!v) return fallback;
  if (auto i = std::get_if<int32_t>(v)) return *i;
  if (auto l = std::get_if<int64_t>(v)) return static_cast<int>(*l);
  return fallback;
}

bool BoolField(const EncodableMap& m, const char* key, bool fallback) {
  const EncodableValue* v = Field(m, key);
  if (!v) return fallback;
  if (auto b = std::get_if<bool>(v)) return *b;
  return fallback;
}

std::wstring StringField(const EncodableMap& m, const char* key,
                         const std::wstring& fallback) {
  const EncodableValue* v = Field(m, key);
  if (!v) return fallback;
  if (auto s = std::get_if<std::string>(v)) return Wide(*s);
  return fallback;
}

CaptureMethod ParseMethod(const std::wstring& s) {
  if (s == L"uia") return CaptureMethod::kUiaOnly;
  if (s == L"copy") return CaptureMethod::kCopyOnly;
  if (s == L"clipboard") return CaptureMethod::kClipboardOnly;
  return CaptureMethod::kAuto;
}

const char* SourceName(CaptureSource s) {
  switch (s) {
    case CaptureSource::kUia:
      return "uia";
    case CaptureSource::kCopy:
      return "copy";
    case CaptureSource::kClipboard:
      return "clipboard";
    case CaptureSource::kNone:
      break;
  }
  return "none";
}

void KeyTap(WORD vk) {
  INPUT in[2]{};
  in[0].type = in[1].type = INPUT_KEYBOARD;
  in[0].ki.wVk = in[1].ki.wVk = vk;
  in[1].ki.dwFlags = KEYEVENTF_KEYUP;
  SendInput(2, in, sizeof(INPUT));
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project,
                             bool start_in_background)
    : project_(project), start_in_background_(start_in_background) {
  char v[8] = {0};
  log_enabled_ = GetEnvironmentVariableA("QL_DESKTOP_LOG", v, sizeof(v)) > 0;
}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }
  RECT frame = GetClientArea();
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      flutter_controller_->engine()->messenger(), "ql/desktop",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        HandleCall(call, std::move(result));
      });

  ocr_ = std::make_unique<OcrService>(
      flutter_controller_->engine()->messenger(), GetHandle());
  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    if (start_in_background_) {
      EnterResident();
    } else {
      EnterApp();
    }
  });
  // Flutter can complete the first frame before the callback is registered.
  flutter_controller_->ForceRedraw();

  taskbar_created_ = RegisterWindowMessageW(L"TaskbarCreated");
  AddTrayIcon();
  // The default hotkey until Dart sends the saved settings.
  RegisterLookupHotkey(MOD_CONTROL | MOD_ALT, 'D');
  return true;
}

void FlutterWindow::OnDestroy() {
  if (hotkey_registered_) UnregisterHotKey(GetHandle(), kHotkeyId);
  RemoveTrayIcon();
  ShutdownSelectionCapture();
  ocr_ = nullptr;
  channel_ = nullptr;
  flutter_controller_ = nullptr;
  Win32Window::OnDestroy();
}

void FlutterWindow::Log(const std::string& line) {
  if (!log_enabled_) return;
  char tmp[MAX_PATH];
  GetTempPathA(MAX_PATH, tmp);
  std::ofstream f(std::string(tmp) + "ql_desktop.log", std::ios::app);
  SYSTEMTIME st;
  GetLocalTime(&st);
  char ts[32];
  sprintf_s(ts, "%02d:%02d:%02d.%03d ", st.wHour, st.wMinute, st.wSecond,
            st.wMilliseconds);
  f << ts << line << "\n";
}

// --- Dart calls -------------------------------------------------------------------

void FlutterWindow::HandleCall(
    const flutter::MethodCall<EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
  const auto& name = call.method_name();
  const auto* args = std::get_if<EncodableMap>(call.arguments());
  static const EncodableMap kEmpty;
  const EncodableMap& a = args ? *args : kEmpty;
  if (name == "configure") {
    capture_ = ParseMethod(StringField(a, "capture", L"auto"));
    keep_in_tray_ = BoolField(a, "keepInTray", true);
    tray_open_ = StringField(a, "trayOpen", tray_open_);
    tray_clipboard_ = StringField(a, "trayClipboard", tray_clipboard_);
    tray_settings_ = StringField(a, "traySettings", tray_settings_);
    tray_quit_ = StringField(a, "trayQuit", tray_quit_);
    tray_tooltip_ = StringField(a, "trayTooltip", tray_tooltip_);
    if (tray_added_) {
      wcsncpy_s(tray_.szTip, tray_tooltip_.c_str(), _TRUNCATE);
      Shell_NotifyIconW(NIM_MODIFY, &tray_);
    }
    std::string hotkey = RegisterLookupHotkey(
        static_cast<UINT>(IntField(a, "modifiers", MOD_CONTROL | MOD_ALT)),
        static_cast<UINT>(IntField(a, "key", 'D')));
    result->Success(EncodableValue(EncodableMap{
        {EncodableValue("hotkey"), EncodableValue(hotkey)},
    }));
  } else if (name == "dismiss") {
    HidePopup(true);
    result->Success();
  } else if (name == "openApp") {
    if (mode_ == Mode::kPopup) {
      // The entry opens in the app window instead of the popup.
      before_popup_ = Mode::kApp;
      mode_ = Mode::kResident;
    }
    EnterApp();
    result->Success();
  } else if (name == "painted") {
    int seq = IntField(a, "seq", -1);
    if (seq == seq_) {
      // Dart runs on this thread (merged UI and platform threads), so the
      // call can arrive late when Dart went on to load the entry. The
      // content time is when Dart had built the frame, from its clock.
      const EncodableValue* sent = Field(a, "sentAtMicros");
      int64_t sent_us = 0;
      if (sent) {
        if (auto l = std::get_if<int64_t>(sent)) sent_us = *l;
        if (auto i = std::get_if<int32_t>(sent)) sent_us = *i;
      }
      char b[160];
      sprintf_s(b,
                "seq %d content %.1f ms after hotkey; call arrived %.1f ms "
                "after it was sent",
                seq, sent_us ? (sent_us - hotkey_us_) / 1000.0 : -1.0,
                sent_us ? (UnixMicros() - sent_us) / 1000.0 : -1.0);
      Log(std::string(b) + "; " + Utf8(StringField(a, "detail", L"")));
    }
    result->Success();
  } else if (name == "getStartup") {
    result->Success(EncodableValue(EncodableMap{
        {EncodableValue("packaged"), EncodableValue(IsPackaged())},
        {EncodableValue("enabled"), EncodableValue(StartAtSignInEnabled())},
    }));
  } else if (name == "setStartup") {
    result->Success(
        EncodableValue(SetStartAtSignIn(BoolField(a, "enabled", false))));
  } else if (name == "log") {
    Log("dart " + Utf8(StringField(a, "line", L"")));
    result->Success();
  } else if (name == "quit") {
    result->Success();
    DestroyWindow(GetHandle());
  } else {
    result->NotImplemented();
  }
}

std::string FlutterWindow::RegisterLookupHotkey(UINT modifiers, UINT key) {
  HWND hwnd = GetHandle();
  if (hotkey_registered_) UnregisterHotKey(hwnd, kHotkeyId);
  hotkey_registered_ = false;
  modifiers &= MOD_ALT | MOD_CONTROL | MOD_SHIFT | MOD_WIN;
  if (modifiers == 0 || key == 0) return "invalid";
  if (RegisterHotKey(hwnd, kHotkeyId, modifiers | MOD_NOREPEAT, key)) {
    hotkey_registered_ = true;
    return "ok";
  }
  DWORD e = GetLastError();
  Log("RegisterHotKey failed " + std::to_string(e));
  return e == ERROR_HOTKEY_ALREADY_REGISTERED ? "in-use" : "invalid";
}

// --- Window modes -------------------------------------------------------------------

void FlutterWindow::SetPopupStyle() {
  HWND hwnd = GetHandle();
  SetWindowLongPtr(hwnd, GWL_STYLE, WS_POPUP | WS_BORDER | WS_CLIPCHILDREN);
  SetWindowLongPtr(hwnd, GWL_EXSTYLE, WS_EX_TOOLWINDOW | WS_EX_TOPMOST);
}

void FlutterWindow::SetAppStyle() {
  HWND hwnd = GetHandle();
  SetWindowLongPtr(hwnd, GWL_STYLE, WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN);
  SetWindowLongPtr(hwnd, GWL_EXSTYLE, 0);
  SetWindowPos(hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
               SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_FRAMECHANGED);
}

void FlutterWindow::TakeForeground() {
  HWND hwnd = GetHandle();
  // The foreground lock can refuse right after another app handled the
  // key; owning the last input event lets it through (spike S1).
  for (int tries = 0; tries < 4; ++tries) {
    SetForegroundWindow(hwnd);
    if (GetForegroundWindow() == hwnd) return;
    KeyTap(kUnassignedKey);
    Sleep(8);
  }
}

void FlutterWindow::EnterApp() {
  HWND hwnd = GetHandle();
  if (mode_ == Mode::kApp) {
    if (IsIconic(hwnd)) ShowWindow(hwnd, SW_RESTORE);
    TakeForeground();
    return;
  }
  if (mode_ == Mode::kStarting) {
    ShowWindow(hwnd, SW_SHOWNORMAL);
  } else {
    ShowWindow(hwnd, SW_HIDE);
    SetAppStyle();
    if (has_app_placement_) {
      WINDOWPLACEMENT p = app_placement_;
      if (p.showCmd != SW_SHOWMAXIMIZED) p.showCmd = SW_SHOWNORMAL;
      SetWindowPlacement(hwnd, &p);
    } else {
      UINT dpi = GetDpiForWindow(hwnd);
      int w = 1100 * dpi / 96, h = 760 * dpi / 96;
      POINT pt;
      GetCursorPos(&pt);
      MONITORINFO mi{sizeof(mi)};
      GetMonitorInfo(MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST), &mi);
      RECT wa = mi.rcWork;
      w = std::min(w, static_cast<int>(wa.right - wa.left));
      h = std::min(h, static_cast<int>(wa.bottom - wa.top));
      SetWindowPos(hwnd, HWND_NOTOPMOST, wa.left + (wa.right - wa.left - w) / 2,
                   wa.top + (wa.bottom - wa.top - h) / 2, w, h,
                   SWP_SHOWWINDOW);
    }
    ShowWindow(hwnd, SW_SHOW);
  }
  mode_ = Mode::kApp;
  TakeForeground();
  SendMode();
}

void FlutterWindow::EnterResident() {
  HWND hwnd = GetHandle();
  if (mode_ == Mode::kApp) {
    has_app_placement_ = GetWindowPlacement(hwnd, &app_placement_) != 0;
  }
  ShowWindow(hwnd, SW_HIDE);
  SetPopupStyle();
  UINT dpi = GetDpiForWindow(hwnd);
  SetWindowPos(hwnd, HWND_TOPMOST, kPark, kPark, kPopupWidthDip * dpi / 96,
               kPopupHeightDip * dpi / 96,
               SWP_NOACTIVATE | SWP_FRAMECHANGED | SWP_SHOWWINDOW);
  mode_ = Mode::kResident;
  SendMode();
}

void FlutterWindow::ShowPopup(CaptureMethod method) {
  HWND hwnd = GetHandle();
  hotkey_at_ = Now();
  hotkey_us_ = UnixMicros();
  HWND fg = GetForegroundWindow();
  if (mode_ != Mode::kPopup) previous_foreground_ = fg;
  // Read the selection while the target window still has the focus.
  CaptureResult capture = CaptureSelection(hwnd, method);

  POINT pt;
  GetCursorPos(&pt);
  MONITORINFO mi{sizeof(mi)};
  HMONITOR monitor = MonitorFromPoint(pt, MONITOR_DEFAULTTONEAREST);
  UINT dpi = 96, dpi_y = 96;
  GetDpiForMonitor(monitor, MDT_EFFECTIVE_DPI, &dpi, &dpi_y);
  GetMonitorInfo(monitor, &mi);
  int w = kPopupWidthDip * dpi / 96, h = kPopupHeightDip * dpi / 96;
  int x = pt.x + 12, y = pt.y + 18;
  if (x + w > mi.rcWork.right) x = mi.rcWork.right - w;
  if (y + h > mi.rcWork.bottom) y = pt.y - h - 8;
  if (x < mi.rcWork.left) x = mi.rcWork.left;
  if (y < mi.rcWork.top) y = mi.rcWork.top;

  ++seq_;
  channel_->InvokeMethod(
      "lookup",
      std::make_unique<EncodableValue>(EncodableMap{
          {EncodableValue("text"), EncodableValue(Utf8(capture.text))},
          {EncodableValue("seq"), EncodableValue(seq_)},
          {EncodableValue("source"), EncodableValue(SourceName(capture.source))},
          {EncodableValue("elevated"), EncodableValue(capture.elevated_target)},
          {EncodableValue("copySkipped"), EncodableValue(capture.copy_skipped)},
          {EncodableValue("captureMs"), EncodableValue(capture.ms)},
          {EncodableValue("sentAtMicros"), EncodableValue(UnixMicros())},
      }));

  UINT flags = SWP_SHOWWINDOW;
  if (mode_ != Mode::kPopup) {
    before_popup_ = mode_ == Mode::kApp ? Mode::kApp : Mode::kResident;
    if (mode_ == Mode::kApp || mode_ == Mode::kStarting) {
      if (mode_ == Mode::kApp) {
        has_app_placement_ = GetWindowPlacement(hwnd, &app_placement_) != 0;
        // Drop the taskbar button: the style takes effect on the next show.
        ShowWindow(hwnd, SW_HIDE);
      }
      SetPopupStyle();
      flags |= SWP_FRAMECHANGED;
    }
  }
  // From the resident window only the position changes. A new size or frame
  // makes the window thread wait for a Flutter frame of that size, which
  // delayed the popup by up to 400 ms.
  RECT now;
  GetWindowRect(hwnd, &now);
  if (now.right - now.left == w && now.bottom - now.top == h &&
      !(flags & SWP_FRAMECHANGED)) {
    flags |= SWP_NOSIZE;
  }
  SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, flags);
  mode_ = Mode::kPopup;
  TakeForeground();
  char b[160];
  sprintf_s(b, "seq %d placed %.1f ms; source %s, %zu chars, capture %.1f ms%s%s",
            seq_, MsSince(hotkey_at_), SourceName(capture.source),
            capture.text.size(), capture.ms,
            GetForegroundWindow() == hwnd ? "" : "; NOT focused",
            capture.clipboard_restored ? "" : "; CLIPBOARD NOT RESTORED");
  Log(b);
  SendMode();
}

void FlutterWindow::HidePopup(bool restore_focus) {
  if (mode_ != Mode::kPopup) return;
  HWND hwnd = GetHandle();
  if (before_popup_ == Mode::kApp) {
    ShowWindow(hwnd, SW_HIDE);
    SetAppStyle();
    if (has_app_placement_) {
      WINDOWPLACEMENT p = app_placement_;
      if (p.showCmd != SW_SHOWMAXIMIZED) p.showCmd = SW_SHOWNOACTIVATE;
      SetWindowPlacement(hwnd, &p);
    }
    ShowWindow(hwnd, SW_SHOWNOACTIVATE);
    mode_ = Mode::kApp;
  } else {
    SetWindowPos(hwnd, HWND_TOPMOST, kPark, kPark, 0, 0,
                 SWP_NOSIZE | SWP_NOACTIVATE);
    mode_ = Mode::kResident;
  }
  if (restore_focus && previous_foreground_ && IsWindow(previous_foreground_)) {
    SetForegroundWindow(previous_foreground_);
  }
  Log(restore_focus ? "popup hidden, focus returned" : "popup hidden");
  channel_->InvokeMethod("hidden", nullptr);
  SendMode();
}

void FlutterWindow::SendMode() {
  const char* m = mode_ == Mode::kApp       ? "app"
                  : mode_ == Mode::kPopup   ? "popup"
                  : mode_ == Mode::kResident ? "resident"
                                             : "starting";
  channel_->InvokeMethod(
      "mode", std::make_unique<EncodableValue>(EncodableMap{
                  {EncodableValue("mode"), EncodableValue(m)},
              }));
}

// --- Tray -----------------------------------------------------------------------------

void FlutterWindow::AddTrayIcon() {
  tray_ = {};
  tray_.cbSize = sizeof(tray_);
  tray_.hWnd = GetHandle();
  tray_.uID = 1;
  tray_.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  tray_.uCallbackMessage = kTrayMessage;
  tray_.hIcon = static_cast<HICON>(LoadImageW(
      GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), 0));
  wcsncpy_s(tray_.szTip, tray_tooltip_.c_str(), _TRUNCATE);
  tray_added_ = Shell_NotifyIconW(NIM_ADD, &tray_) != FALSE;
}

void FlutterWindow::RemoveTrayIcon() {
  if (tray_added_) Shell_NotifyIconW(NIM_DELETE, &tray_);
  tray_added_ = false;
  if (tray_.hIcon) DestroyIcon(tray_.hIcon);
  tray_.hIcon = nullptr;
}

void FlutterWindow::ShowTrayMenu() {
  HWND hwnd = GetHandle();
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, kTrayOpen, tray_open_.c_str());
  AppendMenuW(menu, MF_STRING, kTrayClipboard, tray_clipboard_.c_str());
  AppendMenuW(menu, MF_STRING, kTraySettings, tray_settings_.c_str());
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kTrayQuit, tray_quit_.c_str());
  SetMenuDefaultItem(menu, kTrayOpen, FALSE);
  POINT pt;
  GetCursorPos(&pt);
  // Required so the menu closes when the user clicks elsewhere.
  SetForegroundWindow(hwnd);
  UINT cmd = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, pt.x, pt.y,
                            0, hwnd, nullptr);
  PostMessage(hwnd, WM_NULL, 0, 0);
  DestroyMenu(menu);
  switch (cmd) {
    case kTrayOpen:
      EnterApp();
      break;
    case kTrayClipboard:
      ShowPopup(CaptureMethod::kClipboardOnly);
      break;
    case kTraySettings:
      EnterApp();
      channel_->InvokeMethod("openSettings", nullptr);
      break;
    case kTrayQuit:
      DestroyWindow(hwnd);
      break;
  }
}

// --- Messages ---------------------------------------------------------------------------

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

  if (message == taskbar_created_ && taskbar_created_ != 0) {
    // Explorer restarted; the tray icon is gone.
    tray_added_ = false;
    AddTrayIcon();
    return 0;
  }
  switch (message) {
    case kOcrDoneMessage:
      if (ocr_) ocr_->Complete(static_cast<int>(wparam));
      return 0;
    case WM_HOTKEY:
      if (wparam == kHotkeyId) ShowPopup(capture_);
      return 0;
    case kTrayMessage:
      if (lparam == WM_LBUTTONUP) {
        EnterApp();
      } else if (lparam == WM_RBUTTONUP || lparam == WM_CONTEXTMENU) {
        ShowTrayMenu();
      }
      return 0;
    case kShowAppMessage:
      EnterApp();
      return 0;
    case WM_ACTIVATE:
      if (LOWORD(wparam) == WA_INACTIVE && mode_ == Mode::kPopup) {
        HidePopup(false);
      }
      break;
    case WM_CLOSE:
      // Alt+F4 on the popup hides it; closing the app window keeps the app
      // in the tray when that setting is on.
      if (mode_ == Mode::kPopup) {
        HidePopup(true);
        return 0;
      }
      if (keep_in_tray_ && mode_ == Mode::kApp) {
        EnterResident();
        return 0;
      }
      break;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
