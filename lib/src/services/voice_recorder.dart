import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

/// Records the microphone to a file.
abstract interface class VoiceRecorder {
  /// Asks for microphone access if needed. False when it is refused.
  Future<bool> hasPermission();

  /// Starts recording to [path] (an .m4a file).
  Future<void> start(String path);

  /// Stops recording. Returns the file path, or null if nothing was recorded.
  Future<String?> stop();

  Future<void> dispose();
}

class RecordVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) => _recorder.start(
    const RecordConfig(
      encoder: AudioEncoder.aacLc,
      numChannels: 1,
      iosConfig: IosRecordConfig(
        categoryOptions: [
          IosAudioCategoryOption.defaultToSpeaker,
          IosAudioCategoryOption.allowBluetooth,
          IosAudioCategoryOption.allowBluetoothA2DP,
          // Lets music from another app (a song on YouTube) keep playing
          // while it is recorded through the microphone.
          IosAudioCategoryOption.mixWithOthers,
        ],
      ),
    ),
    path: path,
  );

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> dispose() => _recorder.dispose();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = RecordVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});
