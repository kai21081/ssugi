import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/dictation/domain/dictation_item.dart';
import 'package:ssugi/src/features/dictation/presentation/dictation_controller.dart';
import 'package:ssugi/src/features/recordings/application/recordings_controller.dart';
import 'package:ssugi/src/features/recordings/domain/recording.dart';
import 'package:ssugi/src/features/recordings/presentation/recorder_controller.dart';

import 'helpers/fakes.dart';

void main() {
  group('practiceWords', () {
    test('keeps whole 어절, without punctuation or repeats', () {
      expect(practiceWords('사과를 먹었어요. 사과를 또 먹었어요!'), ['사과를', '먹었어요', '또']);
    });

    test('leaves out words with digits or Latin letters', () {
      expect(practiceWords('사과 3개 OK 좋아'), ['사과', '좋아']);
    });

    test('nothing to practise in an empty text', () {
      expect(practiceWords('  '), isEmpty);
    });
  });

  group('itemsFromRecordings', () {
    final sentence = Recording(
      id: 'a',
      path: '/audio/a.m4a',
      createdAt: DateTime(2026),
      text: '하늘이 파래요',
    );
    final word = Recording(
      id: 'b',
      path: '/audio/b.m4a',
      createdAt: DateTime(2026),
      text: '고양이',
    );

    test('a sentence gives its words, with the recording as context', () {
      final items = itemsFromRecordings([sentence]);
      expect(items.map((i) => i.answer), ['하늘이', '파래요']);
      expect(items.first.contextAudioPath, '/audio/a.m4a');
      expect(items.first.audioPath, isNull);
    });

    test('a single word is played from the recording itself', () {
      final items = itemsFromRecordings([word]);
      expect(items.single.audioPath, '/audio/b.m4a');
      expect(items.single.hasContext, isFalse);
    });

    test('can pick one recording', () {
      final items = itemsFromRecordings([sentence, word], recordingId: 'b');
      expect(items.map((i) => i.answer), ['고양이']);
    });
  });

  group('recording', () {
    late ProviderContainer container;
    late FakeVoiceRecorder recorder;
    late FakeTranscriber transcriber;
    late MemoryRecordingStore store;

    setUp(() {
      recorder = FakeVoiceRecorder();
      transcriber = FakeTranscriber()..heard = '나비가 날아요';
      store = MemoryRecordingStore();
      container = ProviderContainer.test(
        overrides: fakeOverrides(
          recorder: recorder,
          transcriber: transcriber,
          store: store,
        ),
      );
      container.listen(recorderProvider, (_, _) {});
      container.listen(recordingsProvider, (_, _) {});
    });

    Future<void> recordOnce() async {
      final controller = container.read(recorderProvider.notifier);
      await controller.start();
      expect(container.read(recorderProvider).isRecording, isTrue);
      await controller.stop();
    }

    test('a recording is saved with what it says', () async {
      await recordOnce();

      final saved = container.read(recordingsProvider).value!.single;
      expect(saved.text, '나비가 날아요');
      expect(saved.transcribing, isFalse);
      expect(saved.words, ['나비가', '날아요']);
      expect(store.saved.single.text, '나비가 날아요');
      expect(container.read(recorderProvider).isRecording, isFalse);
    });

    test('when nothing is understood, the text can be typed', () async {
      transcriber.heard = null;
      await recordOnce();
      final id = container.read(recordingsProvider).value!.single.id;
      expect(container.read(recordingsProvider).value!.single.text, isNull);

      await container
          .read(recordingsProvider.notifier)
          .setText(id, ' 바람이 불어요 ');
      expect(container.read(recordingsProvider).value!.single.text, '바람이 불어요');
    });

    test('no microphone permission shows an error', () async {
      container = ProviderContainer.test(
        overrides: fakeOverrides(
          recorder: FakeVoiceRecorder(allowed: false),
          store: store,
        ),
      );
      container.listen(recorderProvider, (_, _) {});
      await container.read(recorderProvider.notifier).start();
      expect(container.read(recorderProvider).isRecording, isFalse);
      expect(container.read(recorderProvider).error, isNotNull);
    });

    test('deleting removes the recording and its audio', () async {
      await recordOnce();
      final recording = container.read(recordingsProvider).value!.single;
      await container.read(recordingsProvider.notifier).delete(recording.id);
      expect(container.read(recordingsProvider).value, isEmpty);
      expect(store.deleted, [recording.path]);
    });
  });

  test('받아쓰기 from a recording: the word by voice, the sentence from '
      'the recording', () async {
    final tts = FakeTts();
    final player = FakePlayer();
    final store = MemoryRecordingStore([
      Recording(
        id: 'a',
        path: '/audio/a.m4a',
        createdAt: DateTime(2026),
        text: '하늘이 파래요',
      ),
    ]);
    final container = ProviderContainer.test(
      overrides: fakeOverrides(tts: tts, player: player, store: store),
    );
    await container.read(recordingsProvider.future);
    const source = RecordingSource('a');
    container.listen(dictationControllerProvider(source), (_, _) {});
    final controller = container.read(
      dictationControllerProvider(source).notifier,
    );
    final word = container.read(dictationControllerProvider(source)).current;

    await controller.speak();
    expect(tts.spoken, [word.answer]);
    expect(player.played, isEmpty);

    await controller.speakContext();
    expect(player.played, ['/audio/a.m4a']);
  });
}
