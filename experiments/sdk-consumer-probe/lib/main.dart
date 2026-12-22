import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

void main() => runApp(const ProbeApp());

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        home: FutureBuilder<String>(
          future: _probe(),
          builder: (c, s) => Scaffold(body: Center(child: Text(s.data ?? 'probing'))),
        ),
      );

  Future<String> _probe() async {
    final sdk = LexiconSdkBuilder().withTtsProviders(native: _FlutterTts()).build();
    final r = await sdk.speak('hello', LanguageCode('en'));
    return 'tts: ${r.isSuccess}';
  }
}

class _FlutterTts implements NativeOsTtsProvider {
  final FlutterTts _tts = FlutterTts();
  @override
  String get name => 'flutter_tts';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    await _tts.setLanguage(language.tag);
    await _tts.speak(text);
    return const Success(null);
  }
  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => const [];
}