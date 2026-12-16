import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads Korean text aloud.
abstract interface class TtsService {
  /// Sets up the speech engine. Returns false when the device has no Korean
  /// voice, in which case nothing (or garbled English) would be heard.
  Future<bool> prepare();

  Future<void> speak(String text, {bool slow = false});
  Future<void> stop();
}

class FlutterTtsService implements TtsService {
  FlutterTtsService() : _tts = FlutterTts();

  final FlutterTts _tts;
  Future<bool>? _ready;

  @override
  Future<bool> prepare() => _ready ??= _configure();

  Future<bool> _configure() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // The default iOS audio session is muted by the silent switch and
      // does not take over the speaker. Use playback so speech is heard.
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.duckOthers,
      ], IosTextToSpeechAudioMode.spokenAudio);
    }
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    // setLanguage answers 1 when the language can be spoken. Without a
    // Korean voice the engine keeps its old (often English) voice.
    for (final language in const ['ko-KR', 'ko']) {
      if (await _tts.setLanguage(language) == 1) return true;
    }
    return false;
  }

  @override
  Future<void> speak(String text, {bool slow = false}) async {
    try {
      await prepare();
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.25 : 0.45);
      await _tts.speak(text);
    } catch (error) {
      debugPrint('TTS failed: $error');
    }
  }

  @override
  Future<void> stop() => _tts.stop();
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = FlutterTtsService();
  ref.onDispose(service.stop);
  return service;
});

/// Whether a Korean voice is available on this device.
final koreanVoiceReadyProvider = FutureProvider<bool>((ref) {
  return ref.watch(ttsServiceProvider).prepare();
});
