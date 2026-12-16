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

/// Groups strokes into columns, left to right: a stroke joins the column
/// before it when they overlap horizontally by at least half the narrower
/// one's width (the ㅏ of 하 is one column; its short stroke barely
/// reaching under the next syllable is not enough to join that).
///
/// A Korean syllable never starts with a vowel, so a tall, narrow column
/// (a vertical vowel such as the ㅣ of 니 or 이) always joins the column on
/// its left.
///
/// A column is a syllable or part of one. Each column keeps its strokes in
/// the order they were drawn.
List<List<InkStroke>> columnClusters(List<InkStroke> strokes) {
  final drawn = strokes.where((s) => s.points.isNotEmpty).toList();
  if (drawn.isEmpty) return const [];

  final sorted = [...drawn]..sort((a, b) => a.minX.compareTo(b.minX));
  final groups = <_Group>[];
  for (final stroke in sorted) {
    final last = groups.lastOrNull;
    if (last != null && last.overlaps(stroke)) {
      last.add(stroke);
    } else {
      groups.add(_Group(stroke));
    }
  }

  final inkHeight = InkBounds.of(drawn).height;
  for (var i = groups.length - 1; i > 0; i--) {
    if (groups[i].isVerticalVowel(inkHeight)) {
      groups[i - 1].merge(groups.removeAt(i));
    }
  }
  return [for (final g in groups) g.inDrawingOrder(drawn)];
}

/// Splits handwriting written left to right into at most [expectedCount]
/// syllables using only the gaps between [columnClusters]: neighbours with
/// the narrowest gap are joined first.
///
/// A quick guess, used until the recognizer-guided split is ready or when
/// recognition is unavailable; it can be wrong when syllables overlap (a ㅏ
/// reaching under the next one). `readSyllables` makes the real split.
List<List<InkStroke>> segmentSyllables(
  List<InkStroke> strokes,
  int expectedCount,
) {
  final columns = columnClusters(strokes);
  final groups = [for (final column in columns) _Group.of(column)];

  // Join the narrowest gap until there are as many groups as syllables.
  final target = max(1, expectedCount);
  while (groups.length > target) {
    var join = 0;
    for (var i = 1; i < groups.length - 1; i++) {
      if (groups[i].gapToNext(groups[i + 1]) <
          groups[join].gapToNext(groups[join + 1])) {
        join = i;
      }
    }
    groups[join].merge(groups.removeAt(join + 1));
  }

  final drawn = [for (final column in columns) ...column];
  final order = {for (final s in strokes) s: strokes.indexOf(s)};
  drawn.sort((a, b) => order[a]!.compareTo(order[b]!));
  return [for (final g in groups) g.inDrawingOrder(drawn)];
}

/// True for one complete Hangul syllable such as 가 or 힣, but not a lone
/// letter such as ㄴ.
bool isHangulSyllable(String text) =>
    text.runes.length == 1 &&
    text.runes.first >= 0xAC00 &&
    text.runes.first <= 0xD7A3;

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

  factory _Group.of(List<InkStroke> strokes) {
    final group = _Group(strokes.first);
    strokes.skip(1).forEach(group.add);
    return group;
  }

  final strokes = <InkStroke>{};
  double minX;
  double maxX;

  double get width => maxX - minX;

  double get height {
    final top = strokes.map((s) => s.minY).reduce(min);
    final bottom = strokes.map((s) => s.maxY).reduce(max);
    return bottom - top;
  }

  /// Tall and narrow, like ㅣ or the stem of ㅐ: always part of the
  /// syllable on its left.
  bool isVerticalVowel(double inkHeight) =>
      width < 0.3 * inkHeight && height >= 2.5 * max(width, 1);

  bool overlaps(InkStroke stroke) {
    final overlap = min(maxX, stroke.maxX) - max(minX, stroke.minX);
    if (overlap < 0) return false;
    final narrower = min(width, stroke.maxX - stroke.minX);
    return overlap >= 0.5 * narrower;
  }

  void add(InkStroke stroke) {
    strokes.add(stroke);
    minX = min(minX, stroke.minX);
    maxX = max(maxX, stroke.maxX);
  }

  void merge(_Group other) => other.strokes.forEach(add);

  double gapToNext(_Group next) => next.minX - maxX;

  List<InkStroke> inDrawingOrder(List<InkStroke> drawn) => [
    for (final stroke in drawn)
      if (strokes.contains(stroke)) stroke,
  ];
}
