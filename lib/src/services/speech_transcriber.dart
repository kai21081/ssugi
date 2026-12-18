import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Works out what was said in a recording, so 받아쓰기 knows the answer.
abstract interface class SpeechTranscriber {
  /// The Korean text spoken in the audio file at [path], or null when it
  /// could not be worked out (no speech heard, not allowed, not supported).
  Future<String?> transcribe(String path);
}

/// Apple's speech recognition on iOS, through the `ssugi/speech` channel
/// (ios/Runner/AppDelegate.swift). It runs on the device when the device
/// supports Korean offline; otherwise Apple's servers do it. Other
/// platforms return null and the learner types the text.
class PlatformSpeechTranscriber implements SpeechTranscriber {
  static const _channel = MethodChannel('ssugi/speech');

  @override
  Future<String?> transcribe(String path) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    try {
      final text = await _channel.invokeMethod<String>('transcribe', {
        'path': path,
        'locale': 'ko-KR',
      });
      debugPrint('[speech] heard: $text');
      final trimmed = text?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on PlatformException catch (error) {
      debugPrint('[speech] failed: ${error.code} ${error.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final speechTranscriberProvider = Provider<SpeechTranscriber>(
  (ref) => PlatformSpeechTranscriber(),
);
