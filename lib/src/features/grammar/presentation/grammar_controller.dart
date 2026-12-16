import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/random_provider.dart';
import '../../../common/session_progress.dart';
import '../data/grammar_repository.dart';
import '../domain/grammar_question.dart';

/// A question with its choices in the order they are shown.
class GrammarRound {
  const GrammarRound(this.question, this.choices);

  final GrammarQuestion question;
  final List<String> choices;
}

class GrammarState {
  const GrammarState({
    required this.rounds,
    this.index = 0,
    this.selected,
    this.outcomes = const [],
    this.finished = false,
  });

  final List<GrammarRound> rounds;
  final int index;

  /// The choice the learner picked for the current round.
  final String? selected;
  final List<QuestionOutcome> outcomes;
  final bool finished;

  GrammarRound get current => rounds[index];
  bool get answered => selected != null;
  bool get isCorrect => selected == current.question.answer;

  GrammarState copyWith({
    int? index,
    String? Function()? selected,
    List<QuestionOutcome>? outcomes,
    bool? finished,
  }) {
    return GrammarState(
      rounds: rounds,
      index: index ?? this.index,
      selected: selected != null ? selected() : this.selected,
      outcomes: outcomes ?? this.outcomes,
      finished: finished ?? this.finished,
    );
  }
}

class GrammarController extends Notifier<GrammarState> {
  GrammarController(this.category);

  static const questionsPerSession = 10;

  /// The category to practise, or null for every category.
  final GrammarCategory? category;

  @override
  GrammarState build() {
    final random = ref.read(randomProvider);
    final questions = ref
        .read(grammarRepositoryProvider)
        .questionsFor(category);
    final rounds = [
      for (final q in pickRandom(questions, questionsPerSession, random))
        GrammarRound(q, [q.answer, ...q.wrongChoices]..shuffle(random)),
    ];
    return GrammarState(rounds: rounds);
  }

  void choose(String choice) {
    if (state.answered || state.finished) return;
    final question = state.current.question;
    state = state.copyWith(
      selected: () => choice,
      outcomes: [
        ...state.outcomes,
        QuestionOutcome(
          question: question.prompt,
          correctAnswer: question.completed,
          userAnswer: choice,
          isCorrect: choice == question.answer,
        ),
      ],
    );
  }

  void next() {
    if (!state.answered) return;
    if (state.index + 1 >= state.rounds.length) {
      state = state.copyWith(finished: true, selected: () => null);
      return;
    }
    state = state.copyWith(index: state.index + 1, selected: () => null);
  }
}

final grammarControllerProvider = NotifierProvider.autoDispose
    .family<GrammarController, GrammarState, GrammarCategory?>(
      GrammarController.new,
    );
