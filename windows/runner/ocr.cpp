#include "ocr.h"

#include <flutter/standard_method_codec.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Globalization.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Ocr.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <thread>

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

namespace {

namespace wf = winrt::Windows::Foundation;
namespace wg = winrt::Windows::Globalization;
namespace wi = winrt::Windows::Graphics::Imaging;
namespace wo = winrt::Windows::Media::Ocr;
namespace ws = winrt::Windows::Storage::Streams;

std::string Utf8(const std::wstring_view text) {
  if (text.empty()) return {};
  const int size = WideCharToMultiByte(CP_UTF8, 0, text.data(),
                                       static_cast<int>(text.size()), nullptr,
                                       0, nullptr, nullptr);
  std::string out(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      out.data(), size, nullptr, nullptr);
  return out;
}

std::wstring Wide(const std::string& text) {
  if (text.empty()) return {};
  const int size = MultiByteToWideChar(CP_UTF8, 0, text.data(),
                                       static_cast<int>(text.size()), nullptr,
                                       0);
  std::wstring out(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      out.data(), size);
  return out;
}

// The clipboard's device-independent bitmap as a BMP file, or empty.
std::vector<uint8_t> ClipboardBmp(HWND owner) {
  std::vector<uint8_t> out;
  if (!IsClipboardFormatAvailable(CF_DIB) || !OpenClipboard(owner)) return out;
  HANDLE data = GetClipboardData(CF_DIB);
  if (data != nullptr) {
    const SIZE_T size = GlobalSize(data);
    const auto* dib = static_cast<const uint8_t*>(GlobalLock(data));
    if (dib != nullptr && size >= sizeof(BITMAPINFOHEADER)) {
      const auto* info = reinterpret_cast<const BITMAPINFOHEADER*>(dib);
      DWORD colors = info->biClrUsed;
      if (colors == 0 && info->biBitCount <= 8) colors = 1u << info->biBitCount;
      DWORD offset = info->biSize + colors * sizeof(RGBQUAD);
      if (info->biSize == sizeof(BITMAPINFOHEADER) &&
          info->biCompression == BI_BITFIELDS) {
        offset += 3 * sizeof(DWORD);
      }
      BITMAPFILEHEADER file{};
      file.bfType = 0x4D42;  // "BM"
      file.bfSize = static_cast<DWORD>(sizeof(file) + size);
      file.bfOffBits = static_cast<DWORD>(sizeof(file) + offset);
      const auto* head = reinterpret_cast<const uint8_t*>(&file);
      out.insert(out.end(), head, head + sizeof(file));
      out.insert(out.end(), dib, dib + size);
    }
    if (dib != nullptr) GlobalUnlock(data);
  }
  CloseClipboard();
  return out;
}

}  // namespace

OcrService::OcrService(flutter::BinaryMessenger* messenger, HWND window)
    : window_(window) {
  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "ql/ocr", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    HandleCall(call, std::move(result));
  });
}

OcrService::~OcrService() { channel_ = nullptr; }

void OcrService::HandleCall(
    const flutter::MethodCall<EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
  const std::string& method = call.method_name();
  if (method == "languages") {
    EncodableList tags;
    try {
      for (const auto& lang : wo::OcrEngine::AvailableRecognizerLanguages()) {
        tags.push_back(EncodableValue(Utf8(lang.LanguageTag())));
      }
    } catch (...) {
      // No OCR on this Windows: an empty list.
    }
    result->Success(EncodableValue(tags));
    return;
  }
  if (method == "clipboardImage") {
    std::vector<uint8_t> bmp = ClipboardBmp(window_);
    if (bmp.empty()) {
      result->Success();
    } else {
      result->Success(EncodableValue(bmp));
    }
    return;
  }
  if (method == "recognize") {
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    const std::vector<uint8_t>* bytes = nullptr;
    std::string language;
    if (args != nullptr) {
      auto b = args->find(EncodableValue("bytes"));
      if (b != args->end()) bytes = std::get_if<std::vector<uint8_t>>(&b->second);
      auto l = args->find(EncodableValue("language"));
      if (l != args->end()) {
        if (const auto* s = std::get_if<std::string>(&l->second)) language = *s;
      }
    }
    if (bytes == nullptr || bytes->empty()) {
      result->Error("bad-image", "No image bytes");
      return;
    }
    const int job = next_job_++;
    pending_[job] = std::move(result);
    // OCR blocks for up to a second; the window thread must not wait. The
    // thread holds the shared state, not this object.
    std::thread([shared = shared_, window = window_, job, copy = *bytes,
                 language]() {
      Outcome outcome = Recognize(copy, language);
      {
        std::lock_guard<std::mutex> lock(shared->mutex);
        shared->done[job] = std::move(outcome);
      }
      PostMessage(window, kOcrDoneMessage, static_cast<WPARAM>(job), 0);
    }).detach();
    return;
  }
  result->NotImplemented();
}

void OcrService::Complete(int job) {
  Outcome outcome;
  {
    std::lock_guard<std::mutex> lock(shared_->mutex);
    auto d = shared_->done.find(job);
    if (d == shared_->done.end()) return;
    outcome = std::move(d->second);
    shared_->done.erase(d);
  }
  auto p = pending_.find(job);
  if (p == pending_.end()) return;
  std::unique_ptr<flutter::MethodResult<EncodableValue>> result =
      std::move(p->second);
  pending_.erase(p);
  if (!outcome.error.empty()) {
    result->Error(outcome.error, outcome.error);
    return;
  }
  EncodableMap map;
  map[EncodableValue("text")] = EncodableValue(outcome.text);
  map[EncodableValue("language")] = EncodableValue(outcome.language);
  result->Success(EncodableValue(map));
}

OcrService::Outcome OcrService::Recognize(const std::vector<uint8_t>& bytes,
                                          const std::string& language) {
  Outcome out;
  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
  } catch (...) {
    // Already initialized on this thread.
  }
  try {
    wo::OcrEngine engine{nullptr};
    if (language.empty()) {
      engine = wo::OcrEngine::TryCreateFromUserProfileLanguages();
    } else {
      wg::Language lang{winrt::hstring(Wide(language))};
      if (wo::OcrEngine::IsLanguageSupported(lang)) {
        engine = wo::OcrEngine::TryCreateFromLanguage(lang);
      }
    }
    if (engine == nullptr) {
      out.error = "no-language";
      return out;
    }

    ws::InMemoryRandomAccessStream stream;
    ws::DataWriter writer(stream);
    writer.WriteBytes(winrt::array_view<const uint8_t>(
        bytes.data(), bytes.data() + bytes.size()));
    writer.StoreAsync().get();
    writer.DetachStream();
    stream.Seek(0);

    wi::BitmapDecoder decoder{nullptr};
    try {
      decoder = wi::BitmapDecoder::CreateAsync(stream).get();
    } catch (...) {
      out.error = "bad-image";
      return out;
    }
    // Larger images are scaled down to the engine's limit.
    const uint32_t limit = wo::OcrEngine::MaxImageDimension();
    const uint32_t w = decoder.OrientedPixelWidth();
    const uint32_t h = decoder.OrientedPixelHeight();
    wi::BitmapTransform transform;
    if (w > limit || h > limit) {
      const double scale =
          static_cast<double>(limit) / static_cast<double>((std::max)(w, h));
      transform.ScaledWidth(static_cast<uint32_t>(w * scale));
      transform.ScaledHeight(static_cast<uint32_t>(h * scale));
      transform.InterpolationMode(wi::BitmapInterpolationMode::Fant);
    }
    wi::SoftwareBitmap bitmap =
        decoder
            .GetSoftwareBitmapAsync(wi::BitmapPixelFormat::Bgra8,
                                    wi::BitmapAlphaMode::Premultiplied,
                                    transform,
                                    wi::ExifOrientationMode::RespectExifOrientation,
                                    wi::ColorManagementMode::DoNotColorManage)
            .get();
    wo::OcrResult result = engine.RecognizeAsync(bitmap).get();
    // One line per OCR line, so that the app can join them as it needs.
    std::wstring text;
    for (const auto& line : result.Lines()) {
      if (!text.empty()) text += L"\n";
      text += line.Text().c_str();
    }
    out.text = Utf8(text);
    out.language = Utf8(engine.RecognizerLanguage().LanguageTag());
  } catch (const winrt::hresult_error&) {
    out.error = "failed";
  } catch (...) {
    out.error = "failed";
  }
  return out;
}
