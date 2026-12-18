import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common/random_provider.dart';
import '../../../common/session_progress.dart';
import '../../../common/text_normalizer.dart';
import '../../../services/clip_player.dart';
import '../../../services/handwriting_recognizer.dart';
import '../../../services/tts_service.dart';
import '../../recordings/application/recordings_controller.dart';
import '../../recordings/domain/recording.dart';
import '../data/dictation_repository.dart';
import '../application/syllable_reader.dart';
import '../domain/dictation_item.dart';
import '../domain/syllable_segmenter.dart';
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

/// What the recognizer read, in two ways, so they can be compared.
class DictationReading {
  const DictationReading({this.whole, this.boxes, this.boxStrokes});

  /// The whole handwriting read at once. ML Kit's language model can pull
  /// this toward a real word (니무 → 나무).
  final String? whole;

  /// Each syllable box read on its own, then joined.
  final String? boxes;

  /// How the handwriting was split into boxes for [boxes].
  final List<List<InkStroke>>? boxStrokes;

  /// The reading that decides the verdict.
  String? get graded => boxes ?? whole;
}

class DictationState {
  const DictationState({
    required this.items,
    this.index = 0,
    this.phase = DictationPhase.writing,
    this.reading,
    this.outcomes = const [],
  });

  final List<DictationItem> items;
  final int index;
  final DictationPhase phase;

  /// What the recognizer read for the current item, if anything.
  final DictationReading? reading;
  final List<QuestionOutcome> outcomes;

  DictationItem get current => items[index];
  QuestionOutcome? get lastOutcome =>
      phase == DictationPhase.answered ? outcomes.last : null;
  int get correctCount => outcomes.where((o) => o.isCorrect).length;

  DictationState copyWith({
    int? index,
    DictationPhase? phase,
    DictationReading? Function()? reading,
    List<QuestionOutcome>? outcomes,
  }) {
    return DictationState(
      items: items,
      index: index ?? this.index,
      phase: phase ?? this.phase,
      reading: reading != null ? reading() : this.reading,
      outcomes: outcomes ?? this.outcomes,
    );
  }
}

class DictationController extends Notifier<DictationState> {
  DictationController(this.source);

  static const itemsPerSession = 10;

  final DictationSource source;

  @override
  DictationState build() {
    final all = switch (source) {
      LevelSource(:final level) =>
        ref.read(dictationRepositoryProvider).itemsFor(level),
      RecordingSource(:final recordingId) => itemsFromRecordings(
        ref.read(recordingsProvider).value ?? const [],
        recordingId: recordingId,
      ),
    };
    final items = pickRandom(all, itemsPerSession, ref.read(randomProvider));
    return DictationState(items: items);
  }

  TtsService get _tts => ref.read(ttsServiceProvider);
  ClipPlayer get _player => ref.read(clipPlayerProvider);

  Future<void> speak({bool slow = false}) async {
    final item = state.current;
    if (item.audioPath case final path?) {
      await _tts.stop();
      await _player.play(path, slow: slow);
    } else {
      await _player.stop();
      await _tts.speak(item.answer, slow: slow);
    }
  }

  Future<void> speakContext() async {
    final item = state.current;
    if (item.contextAudioPath case final path?) {
      await _tts.stop();
      await _player.play(path);
    } else if (item.context case final context?) {
      await _player.stop();
      await _tts.speak(context);
    }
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

    final recognizer = ref.read(handwritingRecognizerProvider);
    final answer = state.current.answer;

    // Read the whole word at once…
    final whole = await _bestGuess(recognizer, strokes, width, height);

    // …and each syllable box on its own, where no word-level autocorrect
    // can change one syllable to fit a dictionary word.
    final bySyllable = await readSyllables(
      strokes: strokes,
      expectedCount: syllableCount(answer),
      read: (box) {
        final normalized = normalizeInk(box);
        return _bestGuess(
          recognizer,
          normalized.strokes,
          normalized.width,
          normalized.height,
        );
      },
    );
    debugPrint('[ink] whole: $whole, boxes: ${bySyllable?.text}');
    if (kDebugMode) _printSample(answer, strokes);
    if (!ref.mounted) return;

    final reading = DictationReading(
      whole: whole,
      boxes: bySyllable?.text,
      boxStrokes: bySyllable?.boxes,
    );
    final graded = reading.graded;
    if (graded == null) {
      state = state.copyWith(phase: DictationPhase.selfCheck);
      return;
    }
    // Only the best guess counts. Lower-ranked guesses are often the
    // dictionary word the learner meant to write (시게 → 시계).
    state = state.copyWith(reading: () => reading);
    _record(isCorrect: sameLetters(graded, answer), userAnswer: graded);
  }

  Future<String?> _bestGuess(
    HandwritingRecognizer recognizer,
    List<InkStroke> strokes,
    double width,
    double height,
  ) async {
    try {
      final candidates = await recognizer.recognize(
        strokes,
        width: width,
        height: height,
      );
      return candidates.firstOrNull;
    } catch (error) {
      debugPrint('[ink] recognition failed: $error');
      return null;
    }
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
        reading: () => null,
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
      reading: () => null,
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
    .family<DictationController, DictationState, DictationSource>(
      DictationController.new,
    );

/// 받아쓰기 items from recordings: every word of each recording, spoken by
/// text-to-speech, with the recording itself as the sentence to listen to.
/// A recording of a single word is played as the word.
List<DictationItem> itemsFromRecordings(
  List<Recording> recordings, {
  String? recordingId,
}) {
  final items = <DictationItem>[];
  for (final recording in recordings) {
    if (recordingId != null && recording.id != recordingId) continue;
    final words = recording.words;
    for (final word in words) {
      items.add(
        words.length == 1
            ? DictationItem(word, audioPath: recording.path)
            : DictationItem(word, contextAudioPath: recording.path),
      );
    }
  }
  return items;
}

/// How many syllables (letters, without spaces or punctuation) [answer] has.
int syllableCount(String answer) => normalizeLetters(answer).length;

/// The current handwriting split into syllable boxes by gaps alone: an
/// instant guess for the live grid.
final quickSyllableBoxesProvider = Provider.autoDispose
    .family<List<List<InkStroke>>, int>(
      (ref, expectedCount) =>
          segmentSyllables(ref.watch(handwritingPadProvider), expectedCount),
    );

/// The current handwriting split into syllable boxes the same way it is
/// graded (see [readSyllables]). Runs once the pen has rested for a moment,
/// so it does not read on every point drawn.
final syllableBoxesProvider = FutureProvider.autoDispose
    .family<List<List<InkStroke>>, int>((ref, expectedCount) async {
      final strokes = ref.watch(handwritingPadProvider);
      if (strokes.isEmpty) return const [];

      // Wait for the pen to rest. A newer drawing disposes this one, which
      // cancels the wait.
      var cancelled = false;
      final rested = Completer<void>();
      final timer = Timer(const Duration(milliseconds: 300), rested.complete);
      ref.onDispose(() {
        cancelled = true;
        timer.cancel();
        if (!rested.isCompleted) rested.complete();
      });
      await rested.future;
      if (cancelled) throw const _Superseded();

      final ready = await ref.watch(handwritingReadyProvider.future);
      if (!ready) return segmentSyllables(strokes, expectedCount);

      final recognizer = ref.read(handwritingRecognizerProvider);
      final reading = await readSyllables(
        strokes: strokes,
        expectedCount: expectedCount,
        read: (box) async {
          if (cancelled) return null;
          final normalized = normalizeInk(box);
          try {
            final candidates = await recognizer.recognize(
              normalized.strokes,
              width: normalized.width,
              height: normalized.height,
            );
            return candidates.firstOrNull;
          } catch (_) {
            return null;
          }
        },
      );
      if (cancelled) throw const _Superseded();
      return reading?.boxes ?? segmentSyllables(strokes, expectedCount);
    }, retry: (_, _) => null);

/// The handwriting changed before the split finished; a newer one follows.
class _Superseded implements Exception {
  const _Superseded();
}

/// Prints the handwriting in the format of `test/fixtures/handwriting`, so
/// a writing can be saved as a test case. Debug builds only.
void _printSample(String answer, List<InkStroke> strokes) {
  final sample = jsonEncode({
    'answer': answer,
    'strokes': [
      for (final s in strokes)
        [
          for (final p in s.points)
            [(p.x * 10).round() / 10, (p.y * 10).round() / 10, p.t],
        ],
    ],
  });
  // debugPrint splits long lines; print keeps the sample on one line.
  // ignore: avoid_print
  print('[ink-sample] $sample');
}
