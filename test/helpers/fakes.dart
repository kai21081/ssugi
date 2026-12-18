import 'dart:math';

import 'package:flutter_riverpod/misc.dart';
import 'package:ssugi/src/common/random_provider.dart';
import 'package:ssugi/src/features/recordings/data/recording_store.dart';
import 'package:ssugi/src/features/recordings/domain/recording.dart';
import 'package:ssugi/src/services/clip_player.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';
import 'package:ssugi/src/services/speech_transcriber.dart';
import 'package:ssugi/src/services/tts_service.dart';
import 'package:ssugi/src/services/voice_recorder.dart';

class FakeTts implements TtsService {
  FakeTts({this.hasKorean = true});

  final bool hasKorean;
  final spoken = <String>[];

  @override
  Future<bool> prepare() async => hasKorean;

  @override
  Future<void> speak(String text, {bool slow = false}) async =>
      spoken.add(text);

  @override
  Future<void> stop() async {}
}

class FakeRecognizer implements HandwritingRecognizer {
  FakeRecognizer({
    this.available = true,
    this.failSetup = false,
    this.prepareDelay = Duration.zero,
  });

  final bool available;
  final bool failSetup;
  final Duration prepareDelay;

  /// What [recognize] returns, unless [respond] is set.
  List<String> candidates = const [];

  /// Answers each [recognize] call based on the strokes it gets.
  List<String> Function(List<InkStroke> strokes)? respond;

  @override
  Future<bool> prepare() async {
    await Future<void>.delayed(prepareDelay);
    if (failSetup) throw const HandwritingUnavailable('setup failed');
    return available;
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required double width,
    required double height,
  }) async => respond?.call(strokes) ?? candidates;

  @override
  Future<void> close() async {}
}

class FakePlayer implements ClipPlayer {
  final played = <String>[];

  @override
  Future<void> play(String path, {bool slow = false}) async => played.add(path);

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class FakeVoiceRecorder implements VoiceRecorder {
  FakeVoiceRecorder({this.allowed = true});

  final bool allowed;
  String? recordingTo;

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<void> start(String path) async => recordingTo = path;

  @override
  Future<String?> stop() async {
    final path = recordingTo;
    recordingTo = null;
    return path;
  }

  @override
  Future<void> dispose() async {}
}

class FakeTranscriber implements SpeechTranscriber {
  /// What every recording is heard as; null means not understood.
  String? heard;

  @override
  Future<String?> transcribe(String path) async => heard;
}

class MemoryRecordingStore implements RecordingStore {
  MemoryRecordingStore([List<Recording> initial = const []])
    : saved = [...initial];

  List<Recording> saved;
  final deleted = <String>[];

  @override
  Future<String> audioPathFor(String id) async => '/audio/$id.m4a';

  @override
  Future<List<Recording>> load() async => [...saved];

  @override
  Future<void> save(List<Recording> recordings) async =>
      saved = [...recordings];

  @override
  Future<void> deleteAudio(Recording recording) async =>
      deleted.add(recording.path);
}

List<Override> fakeOverrides({
  FakeTts? tts,
  FakeRecognizer? recognizer,
  FakePlayer? player,
  FakeVoiceRecorder? recorder,
  FakeTranscriber? transcriber,
  MemoryRecordingStore? store,
}) => [
  randomProvider.overrideWithValue(Random(1)),
  ttsServiceProvider.overrideWithValue(tts ?? FakeTts()),
  handwritingRecognizerProvider.overrideWithValue(
    recognizer ?? FakeRecognizer(),
  ),
  clipPlayerProvider.overrideWithValue(player ?? FakePlayer()),
  voiceRecorderProvider.overrideWithValue(recorder ?? FakeVoiceRecorder()),
  speechTranscriberProvider.overrideWithValue(transcriber ?? FakeTranscriber()),
  recordingStoreProvider.overrideWithValue(store ?? MemoryRecordingStore()),
];
