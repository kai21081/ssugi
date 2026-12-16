import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/random_provider.dart';
import '../../../common/session_progress.dart';
import '../../../common/text_normalizer.dart';
import '../../../services/handwriting_recognizer.dart';
import '../../../services/tts_service.dart';
import '../data/dictation_repository.dart';
import '../domain/dictation_item.dart';
import 'handwriting_pad_controller.dart';

enum DictationPhase {
  /// The learner is listening and writing.
  writing,

  /// The handwriting is being recognized.
  checking,

  /// Recognition is not available: the answer is shown and the learner
  /// decides whether their writing matches.
  selfCheck,

  /// The answer for the current item has been decided.
  answered,

  /// Every item is done.
  finished,
}

class DictationState {
  const DictationState({
    required this.items,
    this.index = 0,
    this.phase = DictationPhase.writing,
    this.recognized,
    this.outcomes = const [],
  });

  final List<DictationItem> items;
  final int index;
  final DictationPhase phase;

  /// What the recognizer read for the current item, if anything.
  final String? recognized;
  final List<QuestionOutcome> outcomes;

  DictationItem get current => items[index];
  QuestionOutcome? get lastOutcome =>
      phase == DictationPhase.answered ? outcomes.last : null;
  int get correctCount => outcomes.where((o) => o.isCorrect).length;

  DictationState copyWith({
    int? index,
    DictationPhase? phase,
    String? Function()? recognized,
    List<QuestionOutcome>? outcomes,
  }) {
    return DictationState(
      items: items,
      index: index ?? this.index,
      phase: phase ?? this.phase,
      recognized: recognized != null ? recognized() : this.recognized,
      outcomes: outcomes ?? this.outcomes,
    );
  }
}

class DictationController extends Notifier<DictationState> {
  DictationController(this.level);

  static const itemsPerSession = 10;

  final DictationLevel level;

  @override
  DictationState build() {
    final all = ref.read(dictationRepositoryProvider).itemsFor(level);
    final items = pickRandom(all, itemsPerSession, ref.read(randomProvider));
    return DictationState(items: items);
  }

  TtsService get _tts => ref.read(ttsServiceProvider);

  Future<void> speak({bool slow = false}) =>
      _tts.speak(state.current.answer, slow: slow);

  Future<void> speakContext() async {
    final context = state.current.context;
    if (context != null) await _tts.speak(context);
  }

  /// Reads the handwriting and grades it. Falls back to [DictationPhase.selfCheck]
  /// when recognition is unavailable or fails.
  Future<void> check({required double width, required double height}) async {
    if (state.phase != DictationPhase.writing) return;
    final strokes = ref.read(handwritingPadProvider);
    if (strokes.isEmpty) return;

    state = state.copyWith(phase: DictationPhase.checking);

    // If the Korean model is still downloading, wait for it.
    bool ready;
    try {
      ready = await ref.read(handwritingReadyProvider.future);
    } catch (_) {
      ready = false;
    }
    if (!ref.mounted) return;
    if (!ready) {
      state = state.copyWith(phase: DictationPhase.selfCheck);
      return;
    }

    List<String> candidates;
    try {
      candidates = await ref
          .read(handwritingRecognizerProvider)
          .recognize(strokes, width: width, height: height);
    } catch (error) {
      debugPrint('[ink] recognition failed: $error');
      candidates = const [];
    }
    if (!ref.mounted) return;

    if (candidates.isEmpty) {
      state = state.copyWith(phase: DictationPhase.selfCheck);
      return;
    }
    // Grade only the recognizer's best guess. Lower-ranked guesses are
    // often the dictionary word the learner meant to write (시게 → 시계),
    // which would accept misspellings.
    final read = candidates.first;
    state = state.copyWith(recognized: () => read);
    _record(
      isCorrect: sameLetters(read, state.current.answer),
      userAnswer: read,
    );
  }

  /// The learner's own verdict when checking by eye.
  void selfGrade({required bool isCorrect}) {
    if (state.phase != DictationPhase.selfCheck) return;
    _record(isCorrect: isCorrect, userAnswer: null);
  }

  /// Handwriting recognition can misread writing either way; let the
  /// learner flip the verdict.
  void flipLastVerdict() {
    final last = state.lastOutcome;
    if (last == null) return;
    state = state.copyWith(
      outcomes: [
        ...state.outcomes.sublist(0, state.outcomes.length - 1),
        QuestionOutcome(
          question: last.question,
          correctAnswer: last.correctAnswer,
          userAnswer: last.userAnswer,
          isCorrect: !last.isCorrect,
        ),
      ],
    );
  }

  /// Clears the pad to write the current item again.
  void retry() {
    ref.read(handwritingPadProvider.notifier).clear();
    if (state.phase == DictationPhase.answered) {
      state = state.copyWith(
        phase: DictationPhase.writing,
        recognized: () => null,
        outcomes: state.outcomes.sublist(0, state.outcomes.length - 1),
      );
    } else {
      state = state.copyWith(phase: DictationPhase.writing);
    }
  }

  void next() {
    if (state.phase != DictationPhase.answered) return;
    ref.read(handwritingPadProvider.notifier).clear();
    if (state.index + 1 >= state.items.length) {
      state = state.copyWith(phase: DictationPhase.finished);
      return;
    }
    state = state.copyWith(
      index: state.index + 1,
      phase: DictationPhase.writing,
      recognized: () => null,
    );
    speak();
  }

  void _record({required bool isCorrect, required String? userAnswer}) {
    state = state.copyWith(
      phase: DictationPhase.answered,
      outcomes: [
        ...state.outcomes,
        QuestionOutcome(
          question: '${state.index + 1}번',
          correctAnswer: state.current.answer,
          userAnswer: userAnswer,
          isCorrect: isCorrect,
        ),
      ],
    );
  }
}

final dictationControllerProvider = NotifierProvider.autoDispose
    .family<DictationController, DictationState, DictationLevel>(
      DictationController.new,
    );
