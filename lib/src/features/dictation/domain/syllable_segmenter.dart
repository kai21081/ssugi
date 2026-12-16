import 'dart:math';

import '../../../services/handwriting_recognizer.dart';

/// The smallest rectangle around some strokes.
class InkBounds {
  const InkBounds(this.left, this.top, this.right, this.bottom);

  factory InkBounds.of(List<InkStroke> strokes) => InkBounds(
    strokes.map((s) => s.minX).reduce(min),
    strokes.map((s) => s.minY).reduce(min),
    strokes.map((s) => s.maxX).reduce(max),
    strokes.map((s) => s.maxY).reduce(max),
  );

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
}

/// Splits handwriting written left to right into syllables, at most
/// [expectedCount] of them.
///
/// Strokes whose horizontal extents overlap belong to the same syllable
/// (for example the ㅁ and ㅜ of 무). Parts of one syllable can still stand
/// apart (the ㄴ and ㅣ of 니), so while there are more groups than
/// expected, the two neighbours with the narrowest gap are joined.
///
/// Each syllable keeps its strokes in the order they were drawn.
List<List<InkStroke>> segmentSyllables(
  List<InkStroke> strokes,
  int expectedCount,
) {
  final drawn = strokes.where((s) => s.points.isNotEmpty).toList();
  if (drawn.isEmpty) return const [];

  final sorted = [...drawn]..sort((a, b) => a.minX.compareTo(b.minX));
  final groups = <_Group>[];
  for (final stroke in sorted) {
    final last = groups.lastOrNull;
    if (last != null && stroke.minX <= last.maxX) {
      last.add(stroke);
    } else {
      groups.add(_Group(stroke));
    }
  }

  final target = max(1, expectedCount);
  while (groups.length > target) {
    var narrowest = 0;
    for (var i = 1; i < groups.length - 1; i++) {
      if (groups[i].gapToNext(groups[i + 1]) <
          groups[narrowest].gapToNext(groups[narrowest + 1])) {
        narrowest = i;
      }
    }
    groups[narrowest].merge(groups.removeAt(narrowest + 1));
  }

  return [
    for (final group in groups)
      [
        for (final stroke in drawn)
          if (group.strokes.contains(stroke)) stroke,
      ],
  ];
}

/// Moves [strokes] so that their bounds start at ([margin], [margin]).
/// Returns the moved strokes and the size of the area they now fill.
({List<InkStroke> strokes, double width, double height}) normalizeInk(
  List<InkStroke> strokes, {
  double margin = 10,
}) {
  final b = InkBounds.of(strokes);
  return (
    strokes: [
      for (final s in strokes) s.shift(margin - b.left, margin - b.top),
    ],
    width: b.width + 2 * margin,
    height: b.height + 2 * margin,
  );
}

class _Group {
  _Group(InkStroke first) : minX = first.minX, maxX = first.maxX {
    strokes.add(first);
  }

  final strokes = <InkStroke>{};
  double minX;
  double maxX;

  void add(InkStroke stroke) {
    strokes.add(stroke);
    minX = min(minX, stroke.minX);
    maxX = max(maxX, stroke.maxX);
  }

  void merge(_Group other) => other.strokes.forEach(add);

  double gapToNext(_Group next) => next.minX - maxX;
}
