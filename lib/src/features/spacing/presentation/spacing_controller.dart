import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/random_provider.dart';
import '../../../common/session_progress.dart';
import '../../../services/tts_service.dart';
import '../data/spacing_repository.dart';
import '../domain/spacing_question.dart';

class SpacingState {
  const SpacingState({
    required this.questions,
    this.index = 0,
    this.selectedGaps = const {},
    this.checked = false,
    this.outcomes = const [],
  });

  final List<SpacingQuestion> questions;
  final int index;

  /// Gaps where the learner put a space.
  final Set<int> selectedGaps;

  /// Whether the current answer has been checked.
  final bool checked;
  final List<QuestionOutcome> outcomes;

  SpacingQuestion get current => questions[index];
  bool get finished => outcomes.length == questions.length && !checked;

  /// Spaces the learner left out.
  Set<int> get missingGaps => current.correctGaps.difference(selectedGaps);

  /// Spaces the learner added where none belongs.
  Set<int> get extraGaps => selectedGaps.difference(current.correctGaps);

  bool get isCorrect => missingGaps.isEmpty && extraGaps.isEmpty;

  SpacingState copyWith({
    int? index,
    Set<int>? selectedGaps,
    bool? checked,
    List<QuestionOutcome>? outcomes,
  }) {
    return SpacingState(
      questions: questions,
      index: index ?? this.index,
      selectedGaps: selectedGaps ?? this.selectedGaps,
      checked: checked ?? this.checked,
      outcomes: outcomes ?? this.outcomes,
    );
  }
}

class SpacingController extends Notifier<SpacingState> {
  static const questionsPerSession = 8;

  @override
  SpacingState build() {
    final all = ref.read(spacingRepositoryProvider).questions;
    return SpacingState(
      questions: pickRandom(all, questionsPerSession, ref.read(randomProvider)),
    );
  }

  void toggleGap(int gap) {
    if (state.checked) return;
    final gaps = {...state.selectedGaps};
    if (!gaps.remove(gap)) gaps.add(gap);
    state = state.copyWith(selectedGaps: gaps);
  }

  void check() {
    if (state.checked) return;
    state = state.copyWith(
      checked: true,
      outcomes: [
        ...state.outcomes,
        QuestionOutcome(
          question: '${state.index + 1}번',
          correctAnswer: state.current.sentence,
          userAnswer: state.current.withSpaces(state.selectedGaps),
          isCorrect: state.isCorrect,
        ),
      ],
    );
  }

  void next() {
    if (!state.checked) return;
    final last = state.index + 1 >= state.questions.length;
    state = state.copyWith(
      index: last ? state.index : state.index + 1,
      selectedGaps: const {},
      checked: false,
    );
  }

  /// Reads the sentence aloud; the pauses hint where the spaces go.
  Future<void> speak() =>
      ref.read(ttsServiceProvider).speak(state.current.sentence, slow: true);
}

final spacingControllerProvider =
    NotifierProvider.autoDispose<SpacingController, SpacingState>(
      SpacingController.new,
    );
