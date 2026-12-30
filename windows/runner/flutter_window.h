#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <shellapi.h>

#include <memory>
#include <string>

#include "ocr.h"
#include "selection_capture.h"
#include "win32_window.h"

// Posted by a second instance: show the existing app window.
constexpr UINT kShowAppMessage = WM_APP + 2;

// The app's only window. It is the normal app window, the lookup popup and,
// between lookups, a resident tool window parked off-screen (spike S1, warm
// variant). Hotkey, tray icon and selection capture live here too; Dart talks
// to it over the "ql/desktop" method channel.
class FlutterWindow : public Win32Window {
 public:
  FlutterWindow(const flutter::DartProject& project, bool start_in_background);
  virtual ~FlutterWindow();

 protected:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  enum class Mode { kStarting, kApp, kResident, kPopup };

  void HandleCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  std::string RegisterLookupHotkey(UINT modifiers, UINT key);

  void EnterApp();
  void EnterResident();
  void ShowPopup(CaptureMethod method);
  void HidePopup(bool restore_focus);
  void SetPopupStyle();
  void SetAppStyle();
  void TakeForeground();
  void SendMode();

  void AddTrayIcon();
  void RemoveTrayIcon();
  void ShowTrayMenu();

  void Log(const std::string& line);

  flutter::DartProject project_;
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unique_ptr<OcrService> ocr_;

  bool start_in_background_;
  Mode mode_ = Mode::kStarting;
  // The mode to return to when the popup closes.
  Mode before_popup_ = Mode::kResident;
  WINDOWPLACEMENT app_placement_{sizeof(WINDOWPLACEMENT)};
  bool has_app_placement_ = false;
  HWND previous_foreground_ = nullptr;
  int seq_ = 0;
  LARGE_INTEGER hotkey_at_{};
  int64_t hotkey_us_ = 0;

  bool hotkey_registered_ = false;
  CaptureMethod capture_ = CaptureMethod::kAuto;
  bool keep_in_tray_ = true;
  bool tray_added_ = false;
  NOTIFYICONDATAW tray_{};
  UINT taskbar_created_ = 0;
  std::wstring tray_open_ = L"Open Quick Lookup";
  std::wstring tray_clipboard_ = L"Look up the clipboard";
  std::wstring tray_settings_ = L"Settings";
  std::wstring tray_quit_ = L"Quit";
  std::wstring tray_tooltip_ = L"Quick Lookup";
  bool log_enabled_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
