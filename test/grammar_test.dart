import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/grammar/data/grammar_repository.dart';
import 'package:ssugi/src/features/grammar/domain/grammar_question.dart';
import 'package:ssugi/src/features/grammar/presentation/grammar_controller.dart';

import 'helpers/fakes.dart';

void main() {
  test('every question has one blank and distinct choices', () {
    for (final q in const GrammarRepository().questionsFor(null)) {
      expect('___'.allMatches(q.prompt), hasLength(1), reason: q.prompt);
      expect(q.wrongChoices, isNot(contains(q.answer)), reason: q.prompt);
    }
    for (final c in GrammarCategory.values) {
      expect(const GrammarRepository().questionsFor(c), isNotEmpty);
    }
  });

  group('GrammarController', () {
    late ProviderContainer container;
    final provider = grammarControllerProvider(GrammarCategory.spelling);

    setUp(() {
      container = ProviderContainer.test(overrides: fakeOverrides());
      container.listen(provider, (_, _) {});
    });

    GrammarController controller() => container.read(provider.notifier);
    GrammarState state() => container.read(provider);

    test('only uses the chosen category', () {
      expect(
        state().rounds.map((r) => r.question.category),
        everyElement(GrammarCategory.spelling),
      );
    });

    test('grades the first choice and ignores later taps', () {
      final question = state().current.question;
      controller().choose(question.wrongChoices.first);
      controller().choose(question.answer);

      expect(state().isCorrect, isFalse);
      expect(state().outcomes.single.isCorrect, isFalse);
      expect(state().outcomes.single.correctAnswer, question.completed);
    });

    test('next is ignored until answered, then finishes at the end', () {
      controller().next();
      expect(state().index, 0);

      final total = state().rounds.length;
      for (var i = 0; i < total; i++) {
        controller().choose(state().current.question.answer);
        controller().next();
      }
      expect(state().finished, isTrue);
      expect(state().outcomes.where((o) => o.isCorrect), hasLength(total));
    });
  });
}
