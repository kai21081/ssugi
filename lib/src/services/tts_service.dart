import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads Korean text aloud.
abstract interface class TtsService {
  Future<void> speak(String text, {bool slow = false});
  Future<void> stop();
}

class FlutterTtsService implements TtsService {
  FlutterTtsService() : _tts = FlutterTts() {
    _ready = _configure();
  }

  final FlutterTts _tts;
  late final Future<void> _ready;

  Future<void> _configure() async {
    await _tts.setLanguage('ko-KR');
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  @override
  Future<void> speak(String text, {bool slow = false}) async {
    await _ready;
    await _tts.stop();
    await _tts.setSpeechRate(slow ? 0.25 : 0.45);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() => _tts.stop();
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = FlutterTtsService();
  ref.onDispose(service.stop);
  return service;
});
