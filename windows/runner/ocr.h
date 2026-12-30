#ifndef RUNNER_OCR_H_
#define RUNNER_OCR_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

// Posted to the window when a recognition finished on its worker thread;
// WPARAM is the job id. The window calls OcrService::Complete.
constexpr UINT kOcrDoneMessage = WM_APP + 3;

// Text recognition with the Windows OCR engine (Windows.Media.Ocr), on the
// device and offline. Dart talks to it over the "ql/ocr" method channel:
//   languages      -> list of BCP 47 tags with an installed OCR language
//   clipboardImage -> the clipboard bitmap as BMP bytes, or null
//   recognize      {bytes, language?} -> {text, language} or an error code
// Images stay in memory and are never written to disk.
class OcrService {
 public:
  OcrService(flutter::BinaryMessenger* messenger, HWND window);
  ~OcrService();

  // Runs on the window thread after kOcrDoneMessage.
  void Complete(int job);

 private:
  struct Outcome {
    std::string error;  // Empty on success.
    std::string text;
    std::string language;
  };

  void HandleCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  static Outcome Recognize(const std::vector<uint8_t>& bytes,
                           const std::string& language);

  // Shared with the worker threads, which may outlive this object.
  struct Shared {
    std::mutex mutex;
    std::map<int, Outcome> done;
  };

  HWND window_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::shared_ptr<Shared> shared_ = std::make_shared<Shared>();
  int next_job_ = 1;
  // Touched on the window thread only.
  std::map<int,
           std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>>
      pending_;
};

#endif  // RUNNER_OCR_H_
