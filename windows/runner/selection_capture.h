#ifndef RUNNER_SELECTION_CAPTURE_H_
#define RUNNER_SELECTION_CAPTURE_H_

#include <windows.h>

#include <string>

// How the selected text of the foreground window is read.
enum class CaptureMethod {
  // UI Automation first, then a simulated copy.
  kAuto,
  // UI Automation only; never touches the clipboard.
  kUiaOnly,
  // Simulated copy only.
  kCopyOnly,
  // The current clipboard text only.
  kClipboardOnly,
};

// Where the text came from.
enum class CaptureSource { kNone, kUia, kCopy, kClipboard };

struct CaptureResult {
  std::wstring text;
  CaptureSource source = CaptureSource::kNone;
  // The foreground window runs elevated and this process does not; input
  // and UI Automation are blocked (UIPI).
  bool elevated_target = false;
  // The simulated copy was skipped because the clipboard could not be saved
  // completely (too large, or formats that cannot be copied back).
  bool copy_skipped = false;
  // A simulated copy was made and the saved clipboard could not be put back.
  // Only false after a copy; logged, since the user's clipboard changed.
  bool clipboard_restored = true;
  double ms = 0;
};

// Reads the selection of the foreground window. With a simulated copy every
// clipboard format that can be saved is put back before this returns, so a
// copied image or file list is not lost (risk R-24). Must run on the window's
// thread; [own_window] receives clipboard ownership while restoring.
CaptureResult CaptureSelection(HWND own_window, CaptureMethod method);

// Releases the UI Automation worker. Call once at shutdown.
void ShutdownSelectionCapture();

std::string Utf8(const std::wstring& w);
std::wstring Wide(const std::string& s);

#endif  // RUNNER_SELECTION_CAPTURE_H_
