import '../../../services/handwriting_recognizer.dart';
import '../domain/syllable_segmenter.dart';

/// Handwriting read one syllable box at a time.
class SyllableReading {
  const SyllableReading(this.text, this.boxes);

  /// The boxes' readings joined together.
  final String text;

  /// The strokes in each box, left to right.
  final List<List<InkStroke>> boxes;
}

/// Reads [strokes] one syllable at a time, using [read] (the recognizer's
/// best guess for some strokes) to decide where syllables start and end.
///
/// Gaps alone cannot tell the ㅇ|ㅣ of 이 from the space between two
/// syllables, so this tries every way to group the [columnClusters] into
/// boxes of up to [maxColumnsPerBox] columns, and keeps the split where the
/// most boxes read as one complete syllable. A box that reads as a lone
/// letter (ㄴ, ㅏ) is ruled out, since Korean is written in whole syllables.
/// Ties go to the split closest to [expectedCount] boxes.
///
/// A misspelled syllable (니 for 나) is still a complete syllable, so this
/// does not hide spelling mistakes.
Future<SyllableReading?> readSyllables({
  required List<InkStroke> strokes,
  required int expectedCount,
  required Future<String?> Function(List<InkStroke> strokes) read,
  int maxColumnsPerBox = 4,
}) async {
  final columns = columnClusters(strokes);
  final k = columns.length;
  if (k == 0) return null;

  // Read every run of up to maxColumnsPerBox neighbouring columns once.
  final reads = <(int, int), String?>{};
  for (var end = 1; end <= k; end++) {
    for (
      var start = end - 1;
      start >= 0 && end - start <= maxColumnsPerBox;
      start--
    ) {
      final box = [for (final c in columns.sublist(start, end)) ...c];
      reads[(start, end)] = await read(box);
    }
  }
  if (reads.values.every((r) => r == null)) return null;

  int boxScore(int start, int end) {
    final text = reads[(start, end)];
    if (text != null && isHangulSyllable(text)) return 1;
    // A box is never a lone letter (ㄴ, ㅏ, or a stray "l"): Korean writes
    // whole syllables. Rule it out unless nothing else is possible.
    if (text != null && text.runes.length == 1) return -1000;
    return -1;
  }

  // best[end][boxes]: the best score for columns[0, end) in that many boxes,
  // and where the last box starts.
  final best = List.generate(
    k + 1,
    (_) => List<({int score, int start})?>.filled(k + 1, null),
  );
  best[0][0] = (score: 0, start: 0);
  for (var end = 1; end <= k; end++) {
    for (
      var start = end - 1;
      start >= 0 && end - start <= maxColumnsPerBox;
      start--
    ) {
      for (var boxes = 1; boxes <= end; boxes++) {
        final before = best[start][boxes - 1];
        if (before == null) continue;
        final score = before.score + boxScore(start, end);
        final current = best[end][boxes];
        if (current == null || score > current.score) {
          best[end][boxes] = (score: score, start: start);
        }
      }
    }
  }

  int? chosen;
  for (var boxes = 1; boxes <= k; boxes++) {
    final option = best[k][boxes];
    if (option == null) continue;
    final current = chosen == null ? null : best[k][chosen]!;
    final better =
        current == null ||
        option.score > current.score ||
        (option.score == current.score &&
            (boxes - expectedCount).abs() < (chosen! - expectedCount).abs());
    if (better) chosen = boxes;
  }

  final ranges = <(int, int)>[];
  var end = k;
  for (var boxes = chosen!; boxes > 0; boxes--) {
    final start = best[end][boxes]!.start;
    ranges.insert(0, (start, end));
    end = start;
  }

  return SyllableReading([for (final r in ranges) reads[r] ?? '?'].join(), [
    for (final (start, end) in ranges)
      [for (final c in columns.sublist(start, end)) ...c],
  ]);
}
