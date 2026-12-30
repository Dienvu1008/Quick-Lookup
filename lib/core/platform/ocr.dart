import 'dart:io';

import 'package:flutter/services.dart';

/// Result of recognizing the text of an image.
sealed class OcrOutcome {
  const OcrOutcome();
}

final class OcrText extends OcrOutcome {
  const OcrText(this.text, this.language);

  /// One line per recognized line.
  final String text;

  /// The OCR language that was used (BCP 47).
  final String language;
}

final class OcrFailure extends OcrOutcome {
  const OcrFailure(this.reason);

  /// `no-language` (no OCR language installed for the request),
  /// `bad-image` (not an image the decoder reads), `failed`, `unsupported`.
  final String reason;
}

/// Text recognition on the device. Images stay in memory; nothing is sent
/// anywhere or written to disk (ADR 0009).
abstract interface class TextRecognizer {
  /// Whether this platform has a recognizer at all.
  bool get isSupported;

  /// OCR languages installed on the device (BCP 47 tags, e.g. `en-US`).
  Future<List<String>> languages();

  /// The image on the clipboard, as encoded bytes; null when there is none.
  Future<Uint8List?> clipboardImage();

  /// Recognizes [image] (PNG, JPEG, BMP, GIF or TIFF bytes). With
  /// [language], that OCR language; otherwise the user's profile languages.
  Future<OcrOutcome> recognize(Uint8List image, {String? language});
}

/// Windows: the built-in Windows.Media.Ocr engine, through the runner's
/// "ql/ocr" channel.
final class WindowsTextRecognizer implements TextRecognizer {
  WindowsTextRecognizer([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('ql/ocr');

  final MethodChannel _channel;

  @override
  bool get isSupported => true;

  @override
  Future<List<String>> languages() async {
    try {
      final list = await _channel.invokeListMethod<String>('languages');
      return list ?? const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<Uint8List?> clipboardImage() async {
    try {
      return await _channel.invokeMethod<Uint8List>('clipboardImage');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<OcrOutcome> recognize(Uint8List image, {String? language}) async {
    try {
      final r = await _channel.invokeMapMethod<String, Object?>('recognize', {
        'bytes': image,
        'language': ?language,
      });
      final text = r?['text'];
      final lang = r?['language'];
      if (text is! String) return const OcrFailure('failed');
      return OcrText(text, lang is String ? lang : '');
    } on PlatformException catch (e) {
      return OcrFailure(e.code);
    } on MissingPluginException {
      return const OcrFailure('unsupported');
    }
  }
}

/// Platforms without a built-in recognizer the app uses (Android: ML Kit
/// would add Google Play services terms and 20 MB; not chosen, ADR 0009).
final class NoTextRecognizer implements TextRecognizer {
  const NoTextRecognizer();

  @override
  bool get isSupported => false;

  @override
  Future<List<String>> languages() async => const [];

  @override
  Future<Uint8List?> clipboardImage() async => null;

  @override
  Future<OcrOutcome> recognize(Uint8List image, {String? language}) async =>
      const OcrFailure('unsupported');
}

TextRecognizer platformTextRecognizer() =>
    Platform.isWindows ? WindowsTextRecognizer() : const NoTextRecognizer();

/// The OCR language among [installed] for a dictionary language [tag]
/// (`en` matches `en-US`), or null when none is installed.
String? ocrLanguageFor(String tag, List<String> installed) {
  final base = tag.toLowerCase();
  for (final t in installed) {
    final l = t.toLowerCase();
    if (l == base || l.startsWith('$base-')) return t;
  }
  // Chinese OCR languages are named by script (zh-Hans, zh-Hant).
  if (base == 'zh') {
    for (final t in installed) {
      if (t.toLowerCase().startsWith('zh')) return t;
    }
  }
  return null;
}

final _cjkSpace = RegExp(
  r'(?<=[\u3400-\u4DBF\u4E00-\u9FFF\u3000-\u303F\uFF00-\uFFEF]) +(?=[\u3400-\u4DBF\u4E00-\u9FFF\u3000-\u303F\uFF00-\uFFEF])',
);
final _hyphenBreak = RegExp(r'(\p{Ll})-\n(\p{Ll})', unicode: true);

/// OCR lines joined into reading text: lines of one paragraph become one
/// line (so that sentences are not cut at line ends), a word hyphenated at
/// a line end is joined, an empty line stays a paragraph break, and the
/// spaces Windows puts between Chinese characters are removed.
String ocrTextForReading(String lines) {
  var text = lines
      .replaceAll('\r\n', '\n')
      .replaceAllMapped(_hyphenBreak, (m) => '${m[1]}${m[2]}');
  final paragraphs = text.split(RegExp(r'\n\s*\n'));
  text = [
    for (final p in paragraphs)
      p.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).join(' '),
  ].where((p) => p.isNotEmpty).join('\n\n');
  return text.replaceAll(_cjkSpace, '');
}
