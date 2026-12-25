import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Text another app sent: the selection menu, the share sheet, a
/// `quicklookup://lookup` link or the clipboard tile (Android).
final class IntakeRequest {
  const IntakeRequest({required this.origin, required this.text, this.lang});

  /// From the platform channel; every value is untrusted (spike S6,
  /// finding 5). Whitespace is collapsed and the text cut to [maxChars].
  factory IntakeRequest.from(Map<Object?, Object?> m) {
    String? s(Object? v) => v is String ? v : null;
    final text = (s(m['text']) ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    final lang = s(m['lang'])?.trim();
    return IntakeRequest(
      origin: switch (s(m['origin'])) {
        final o? when origins.contains(o) => o,
        _ => 'share',
      },
      text: text.length > maxChars ? text.substring(0, maxChars) : text,
      lang: lang == null || lang.isEmpty || lang.length > 35 ? null : lang,
    );
  }

  static const origins = {'selection', 'share', 'link', 'clipboard'};

  /// Longer text is cut; lookup reads the first word or phrase anyway.
  static const maxChars = 200;

  final String origin;
  final String text;

  /// A language tag from a link; used only if that language is installed.
  final String? lang;
}

/// Android intake (ADR 0003 `ShareIntake`), over `ql/intake`
/// (`MainActivity.kt`, `IntakeActivity.kt`).
abstract interface class Intake {
  /// The request the app was started with, once.
  Future<IntakeRequest?> initial();

  /// Requests while the app runs.
  Stream<IntakeRequest> get requests;

  /// Sends the app to the back, so the user is in the app they came from.
  Future<void> toCaller();
}

final class NoIntake implements Intake {
  const NoIntake();
  @override
  Future<IntakeRequest?> initial() async => null;
  @override
  Stream<IntakeRequest> get requests => const Stream.empty();
  @override
  Future<void> toCaller() async {}
}

final class AndroidIntake implements Intake {
  AndroidIntake([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('ql/intake') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'intake' && call.arguments is Map) {
        _requests.add(IntakeRequest.from(call.arguments as Map));
      }
      return null;
    });
  }

  static Intake forPlatform() =>
      Platform.isAndroid ? AndroidIntake() : const NoIntake();

  final MethodChannel _channel;
  final _requests = StreamController<IntakeRequest>.broadcast();

  @override
  Future<IntakeRequest?> initial() async {
    final m = await _channel.invokeMethod<Map<Object?, Object?>>('initial');
    return m == null ? null : IntakeRequest.from(m);
  }

  @override
  Stream<IntakeRequest> get requests => _requests.stream;

  @override
  Future<void> toCaller() => _channel.invokeMethod('toCaller');
}
