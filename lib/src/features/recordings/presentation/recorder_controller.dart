import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/clip_player.dart';
import '../../../services/tts_service.dart';
import '../../../services/voice_recorder.dart';
import '../application/recordings_controller.dart';
import '../data/recording_store.dart';

class RecorderState {
  const RecorderState({this.startedAt, this.error});

  /// When the current recording started; null when not recording.
  final DateTime? startedAt;

  /// Why the last attempt to record failed, for the learner.
  final String? error;

  bool get isRecording => startedAt != null;
}

/// Starts and stops the microphone; a finished recording is added to
/// [recordingsProvider].
class RecorderController extends Notifier<RecorderState> {
  /// Recordings are cut off here: long clips make poor 받아쓰기, and Apple's
  /// speech recognition handles about a minute at most.
  static const maxLength = Duration(seconds: 60);

  Timer? _limit;
  String? _id;

  @override
  RecorderState build() {
    ref.onDispose(() => _limit?.cancel());
    return const RecorderState();
  }

  Future<void> start() async {
    if (state.isRecording) return;
    final recorder = ref.read(voiceRecorderProvider);
    if (!await recorder.hasPermission()) {
      state = const RecorderState(
        error: '마이크를 쓸 수 없어요. 설정에서 Ssugi의 마이크 권한을 켜 주세요.',
      );
      return;
    }
    await ref.read(ttsServiceProvider).stop();
    await ref.read(clipPlayerProvider).stop();

    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final path = await ref.read(recordingStoreProvider).audioPathFor(id);
    try {
      await recorder.start(path);
    } catch (error) {
      state = RecorderState(error: '녹음을 시작하지 못했어요. ($error)');
      return;
    }
    if (!ref.mounted) return;
    _id = id;
    state = RecorderState(startedAt: DateTime.now());
    _limit = Timer(maxLength, stop);
  }

  Future<void> stop() async {
    if (!state.isRecording) return;
    _limit?.cancel();
    final id = _id!;
    final path = await ref.read(voiceRecorderProvider).stop();
    if (!ref.mounted) return;
    state = const RecorderState();
    if (path != null) {
      await ref.read(recordingsProvider.notifier).add(id: id, path: path);
    }
  }
}

final recorderProvider =
    NotifierProvider.autoDispose<RecorderController, RecorderState>(
      RecorderController.new,
    );
