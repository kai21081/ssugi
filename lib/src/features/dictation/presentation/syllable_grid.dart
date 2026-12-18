import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../services/handwriting_recognizer.dart';
import '../domain/syllable_segmenter.dart';
import '../domain/dictation_item.dart';
import 'dictation_controller.dart';

/// A live copy of the handwriting, split into one box per syllable.
class SyllableGrid extends ConsumerWidget {
  const SyllableGrid({
    super.key,
    required this.source,
    required this.expectedCount,
  });

  final DictationSource source;

  /// How many syllables the answer has; the writing is split into at most
  /// this many boxes.
  final int expectedCount;

  static const _boxSize = 64.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // While writing: the split used for grading, redone when the pen
    // rests, with a quick split by gaps until the first one is ready.
    // After checking: the split the per-box reading actually used.
    final quick = ref.watch(quickSyllableBoxesProvider(expectedCount));
    // While a new split is being read, its previous value is out of date
    // (it lacks the latest strokes), so show the quick split meanwhile.
    final gradedAsync = ref.watch(syllableBoxesProvider(expectedCount));
    final graded = gradedAsync.isLoading ? null : gradedAsync.value;
    final checked = ref.watch(
      dictationControllerProvider(source).select((s) => s.reading?.boxStrokes),
    );
    final List<List<InkStroke>> syllables = checked ?? graded ?? quick;
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: _boxSize,
      child: syllables.isEmpty
          ? Center(
              child: Text(
                '위에 쓰면 여기에 한 칸에 한 글자씩 나뉘어요',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: syllables.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, i) => Container(
                key: ValueKey('syllable-box-$i'),
                width: _boxSize,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  border: Border.all(color: scheme.outline),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: CustomPaint(
                  painter: _BoxPainter(syllables[i], scheme.onSurface),
                ),
              ),
            ),
    );
  }
}

/// Draws strokes scaled to fit their box, keeping their shape.
class _BoxPainter extends CustomPainter {
  _BoxPainter(this.strokes, this.color);

  final List<InkStroke> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty) return;
    const padding = 8.0;
    final b = InkBounds.of(strokes);
    final scale = min(
      (size.width - 2 * padding) / max(b.width, 1),
      (size.height - 2 * padding) / max(b.height, 1),
    );
    final dx = (size.width - b.width * scale) / 2 - b.left * scale;
    final dy = (size.height - b.height * scale) / 2 - b.top * scale;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      final points = [
        for (final p in stroke.points)
          Offset(p.x * scale + dx, p.y * scale + dy),
      ];
      if (points.length == 1) {
        canvas.drawCircle(points.first, 1.5, paint);
        continue;
      }
      canvas.drawPath(Path()..addPolygon(points, false), paint);
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.strokes != strokes || old.color != color;
}
