import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/dictation/domain/dictation_item.dart';
import 'package:ssugi/src/features/dictation/presentation/dictation_controller.dart';
import 'package:ssugi/src/features/dictation/presentation/handwriting_pad_controller.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';

import 'helpers/fakes.dart';

void main() {
  late ProviderContainer container;
  late FakeTts tts;
  late FakeRecognizer recognizer;
  final provider = dictationControllerProvider(
    const LevelSource(DictationLevel.batchim),
  );

  Future<void> setUpWith({required bool available}) async {
    tts = FakeTts();
    recognizer = FakeRecognizer(available: available);
    container = ProviderContainer.test(
      overrides: fakeOverrides(tts: tts, recognizer: recognizer),
    );
    container.listen(provider, (_, _) {});
    container.listen(handwritingPadProvider, (_, _) {});
    await container.read(handwritingReadyProvider.future);
  }

  DictationController controller() => container.read(provider.notifier);
  DictationState state() => container.read(provider);

  void write() {
    final pad = container.read(handwritingPadProvider.notifier);
    pad.startStroke(0, 0);
    pad.extendStroke(10, 10);
  }

  Future<void> check() => controller().check(width: 300, height: 200);

  group('with handwriting recognition', () {
    setUp(() => setUpWith(available: true));

    test('does nothing when nothing is written', () async {
      await check();
      expect(state().phase, DictationPhase.writing);
    });

    test('correct when the best guess matches the answer', () async {
      recognizer.candidates = [state().current.answer, '다른글자'];
      write();
      await check();

      expect(state().phase, DictationPhase.answered);
      expect(state().lastOutcome!.isCorrect, isTrue);
      expect(state().reading!.graded, state().current.answer);
    });

    test('a lower-ranked guess does not count', () async {
      // The learner misspelled it; the recognizer's second guess is the
      // dictionary word.
      recognizer.candidates = ['틀린글자', state().current.answer];
      write();
      await check();

      expect(state().lastOutcome!.isCorrect, isFalse);
      expect(state().reading!.graded, '틀린글자');
    });

    test('the learner can flip the verdict', () async {
      recognizer.candidates = ['틀린글자'];
      write();
      await check();

      expect(state().lastOutcome!.isCorrect, isFalse);
      expect(state().reading!.graded, '틀린글자');
      controller().flipLastVerdict();
      expect(state().lastOutcome!.isCorrect, isTrue);
      controller().flipLastVerdict();
      expect(state().lastOutcome!.isCorrect, isFalse);
      expect(state().outcomes, hasLength(1));
    });

    test('retry clears the pad and discards the verdict', () async {
      recognizer.candidates = ['틀린글자'];
      write();
      await check();
      controller().retry();

      expect(state().phase, DictationPhase.writing);
      expect(state().outcomes, isEmpty);
      expect(container.read(handwritingPadProvider), isEmpty);
    });

    test('next speaks the following item and finishes at the end', () async {
      final total = state().items.length;
      for (var i = 0; i < total; i++) {
        recognizer.candidates = [state().current.answer];
        write();
        await check();
        controller().next();
      }
      expect(state().phase, DictationPhase.finished);
      expect(state().correctCount, total);
      expect(tts.spoken, hasLength(total - 1));
    });

    test('falls back to self-check when nothing is recognized', () async {
      recognizer.candidates = const [];
      write();
      await check();
      expect(state().phase, DictationPhase.selfCheck);
    });
  });

  test('waits for the model download before checking', () async {
    tts = FakeTts();
    recognizer = FakeRecognizer(prepareDelay: const Duration(milliseconds: 50))
      ..candidates = ['?'];
    container = ProviderContainer.test(
      overrides: fakeOverrides(tts: tts, recognizer: recognizer),
    );
    container.listen(provider, (_, _) {});
    container.listen(handwritingPadProvider, (_, _) {});
    recognizer.candidates = [state().current.answer];
    write();

    final checking = check();
    expect(state().phase, DictationPhase.checking);
    await checking;
    expect(state().lastOutcome!.isCorrect, isTrue);
  });

  test('falls back to self-check when setup fails', () async {
    tts = FakeTts();
    recognizer = FakeRecognizer(failSetup: true);
    container = ProviderContainer.test(
      overrides: fakeOverrides(tts: tts, recognizer: recognizer),
    );
    container.listen(provider, (_, _) {});
    container.listen(handwritingPadProvider, (_, _) {});
    write();
    await check();
    expect(state().phase, DictationPhase.selfCheck);
  });

  test('grades the per-box reading when the whole reading differs', () async {
    tts = FakeTts();
    // The whole word gets autocorrected to the answer, but the boxes read
    // what was actually written.
    recognizer = FakeRecognizer()
      ..respond = (strokes) => strokes.length > 1 ? ['정답'] : ['오'];
    container = ProviderContainer.test(
      overrides: fakeOverrides(tts: tts, recognizer: recognizer),
    );
    container.listen(provider, (_, _) {});
    container.listen(handwritingPadProvider, (_, _) {});
    await container.read(handwritingReadyProvider.future);
    recognizer.respond = (strokes) =>
        strokes.length > 1 ? [state().current.answer] : ['오'];

    // Two strokes far apart: one per syllable box.
    final pad = container.read(handwritingPadProvider.notifier);
    pad.startStroke(0, 0);
    pad.extendStroke(20, 40);
    pad.startStroke(200, 0);
    pad.extendStroke(220, 40);
    await check();

    final reading = state().reading!;
    expect(reading.whole, state().current.answer);
    expect(reading.boxes, '오오');
    expect(state().lastOutcome!.isCorrect, isFalse);
  });

  group('without handwriting recognition', () {
    setUp(() => setUpWith(available: false));

    test('shows the answer and lets the learner grade it', () async {
      write();
      await check();
      expect(state().phase, DictationPhase.selfCheck);

      controller().selfGrade(isCorrect: true);
      expect(state().phase, DictationPhase.answered);
      expect(state().lastOutcome!.isCorrect, isTrue);
    });
  });

  test('pad undo removes the last stroke', () {
    container = ProviderContainer.test();
    container.listen(handwritingPadProvider, (_, _) {});
    final pad = container.read(handwritingPadProvider.notifier);
    pad.startStroke(0, 0);
    pad.extendStroke(1, 1);
    pad.startStroke(5, 5);
    expect(container.read(handwritingPadProvider), hasLength(2));
    expect(container.read(handwritingPadProvider).first.points, hasLength(2));
    pad.undo();
    expect(container.read(handwritingPadProvider), hasLength(1));
    expect(container.read(handwritingPadProvider).first, isA<InkStroke>());
  });
}
