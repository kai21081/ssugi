import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/spacing/data/spacing_repository.dart';
import 'package:ssugi/src/features/spacing/domain/spacing_question.dart';
import 'package:ssugi/src/features/spacing/presentation/spacing_controller.dart';

import 'helpers/fakes.dart';

void main() {
  group('SpacingQuestion', () {
    final q = SpacingQuestion('나도 할 수 있다', '');

    test('splits letters and finds the gaps that need a space', () {
      expect(q.letters, ['나', '도', '할', '수', '있', '다']);
      expect(q.correctGaps, {1, 2, 3});
      expect(q.gapCount, 5);
    });

    test('rebuilds the sentence from chosen gaps', () {
      expect(q.withSpaces(q.correctGaps), '나도 할 수 있다');
      expect(q.withSpaces({1}), '나도 할수있다');
    });

    test('every bundled sentence round-trips', () {
      for (final q in SpacingRepository().questions) {
        expect(q.withSpaces(q.correctGaps), q.sentence);
        expect(q.sentence, isNot(contains('  ')));
      }
    });
  });

  group('SpacingController', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer.test(overrides: fakeOverrides());
      container.listen(spacingControllerProvider, (_, _) {});
    });

    SpacingController controller() =>
        container.read(spacingControllerProvider.notifier);
    SpacingState state() => container.read(spacingControllerProvider);

    test('correct spacing is graded correct', () {
      for (final gap in state().current.correctGaps) {
        controller().toggleGap(gap);
      }
      controller().check();
      expect(state().isCorrect, isTrue);
      expect(state().outcomes.single.isCorrect, isTrue);
    });

    test('reports missing and extra spaces', () {
      final correct = state().current.correctGaps;
      final missing = correct.first;
      final extra = List.generate(
        state().current.gapCount,
        (i) => i,
      ).firstWhere((i) => !correct.contains(i));
      for (final gap in correct.skip(1)) {
        controller().toggleGap(gap);
      }
      controller().toggleGap(extra);
      controller().check();

      expect(state().missingGaps, {missing});
      expect(state().extraGaps, {extra});
      expect(state().outcomes.single.isCorrect, isFalse);
    });

    test('cannot change gaps after checking', () {
      controller().check();
      controller().toggleGap(0);
      expect(state().selectedGaps, isEmpty);
    });

    test('finishes after the last question', () {
      final total = state().questions.length;
      for (var i = 0; i < total; i++) {
        expect(state().finished, isFalse);
        controller().check();
        controller().next();
      }
      expect(state().finished, isTrue);
      expect(state().outcomes, hasLength(total));
    });
  });
}
