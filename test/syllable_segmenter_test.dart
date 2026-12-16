import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/dictation/domain/syllable_segmenter.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';

/// A straight stroke from (x1, y1) to (x2, y2).
InkStroke line(double x1, double y1, double x2, double y2) =>
    InkStroke([InkPoint(x1, y1, 0), InkPoint(x2, y2, 1)]);

void main() {
  // Shaped like the 니무 in the screenshot: ㄴ and ㅣ of 니 stand apart,
  // and the gap between 니 and 무 is wider.
  final nieun = line(140, 880, 330, 1070);
  final iVowel = line(345, 860, 355, 1240);
  final mieum = line(490, 860, 625, 1075);
  final uBar = line(445, 1130, 665, 1020);
  final uStem = line(575, 1100, 605, 1320);
  final strokes = [nieun, iVowel, mieum, uBar, uStem];

  test('splits 니무 into two syllables at the widest gap', () {
    final syllables = segmentSyllables(strokes, 2);
    expect(syllables, [
      [nieun, iVowel],
      [mieum, uBar, uStem],
    ]);
  });

  test('overlapping strokes stay together', () {
    // ㅁ, ㅜ bar, and ㅜ stem overlap horizontally.
    expect(segmentSyllables([mieum, uBar, uStem], 3), hasLength(1));
  });

  test(
    'a vertical vowel never starts a syllable, even if more are expected',
    () {
      expect(columnClusters(strokes), [
        [nieun, iVowel],
        [mieum, uBar, uStem],
      ]);
      expect(segmentSyllables(strokes, 3), hasLength(2));
    },
  );

  test('the first column stays even when it is narrow', () {
    final stem = line(0, 0, 10, 300);
    expect(columnClusters([stem]), [
      [stem],
    ]);
  });

  test('keeps strokes in drawing order within a syllable', () {
    final syllables = segmentSyllables([uStem, mieum, uBar], 1);
    expect(syllables.single, [uStem, mieum, uBar]);
  });

  test('handles no strokes and a zero count', () {
    expect(segmentSyllables(const [], 2), isEmpty);
    expect(segmentSyllables(strokes, 0), hasLength(1));
  });

  test('normalizeInk moves strokes to the margin', () {
    final box = normalizeInk([mieum, uBar], margin: 10);
    expect(box.width, closeTo(665 - 445 + 20, 0.001));
    expect(box.height, closeTo(1130 - 860 + 20, 0.001));
    final b = InkBounds.of(box.strokes);
    expect(b.left, 10);
    expect(b.top, 10);
  });
}
