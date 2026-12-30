# ADR 0009: On-device text recognition (OCR)

Status: Accepted for Windows; Android deferred. Date: 2026-12-30. Phase 03, step 2.

## Problem

Reading mode should take text from a picture: a photo of a page, a screenshot, a scanned worksheet. The app is offline-first and its privacy policy promises that nothing leaves the device.

## Options

| Option | Platform | Offline | Cost and terms | Size | Verdict |
|---|---|---|---|---|---|
| **Windows.Media.Ocr** (built into Windows 10 and 11) | Windows | Yes | Part of Windows; no extra terms | 0 (uses the OCR feature of installed Windows languages) | **Chosen for Windows** |
| Google ML Kit Text Recognition v2, bundled models | Android | Yes | Free, closed source, Google's ML Kit terms; Latin and Chinese scripts, no Vietnamese-specific model | About 4 MB per script | Owner decision (legal terms) |
| Tesseract (Apache 2.0) through a plugin, with `tessdata` | Android, Windows | Yes | Open source | 10 to 25 MB per language; slower; plugin maintenance varies | Fallback if ML Kit terms are refused |
| A cloud OCR API | Any | No | Paid, sends images away | 0 | Rejected: breaks the offline promise and the privacy policy |

## Decision

1. **Windows**: the runner's `OcrService` (`windows/runner/ocr.cpp`, C++/WinRT, `windowsapp.lib`) exposes `languages`, `clipboardImage` and `recognize` on the `ql/ocr` channel. Recognition runs on a worker thread; the result returns to the window thread through `kOcrDoneMessage`. Images larger than `OcrEngine::MaxImageDimension` are scaled down. The clipboard image is read as `CF_DIB` and handed to Dart as BMP bytes.
2. **Language**: the reading language picks the installed OCR language (`en` matches `en-US`, `zh` matches `zh-Hans`). When Windows has no OCR for it, the user's profile languages are used and the user is told how to add the language's OCR feature in Windows Settings.
3. **Text for reading**: OCR lines of one paragraph are joined into one line, a lower-case word hyphenated at a line end is joined, and the spaces Windows puts between Chinese characters are removed (`ocrTextForReading`). The text goes into the reading text box for the user to check and correct before reading.
4. **Privacy**: images are read into memory, recognized on the device and dropped with the text; nothing is written to disk or sent. The privacy policy says so.
5. **Android**: `NoTextRecognizer`; the image buttons are hidden. Adding ML Kit means accepting Google's terms, an owner decision; the `TextRecognizer` interface is the integration point for either ML Kit or Tesseract.

## Consequences

- Quality depends on the Windows OCR languages the user has installed. Vietnamese OCR exists in Windows (`vi`); accents are its weakest point, hence the "check the text" note.
- The MSIX needs no new capability; `runFullTrust` already covers WinRT calls from the desktop app.
- A test image was recognized exactly on the development PC (Windows 11, `en-US` OCR) on 2026-12-30.
