import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../services/handwriting_recognizer.dart';
import 'handwriting_pad_controller.dart';

/// A ruled area the learner writes on with a finger or pen.
class HandwritingPad extends ConsumerWidget {
  const HandwritingPad({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strokes = ref.watch(handwritingPadProvider);
    final pad = ref.read(handwritingPadProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border.all(color: scheme.outlineVariant, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: GestureDetector(
          onPanStart: enabled
              ? (d) => pad.startStroke(d.localPosition.dx, d.localPosition.dy)
              : null,
          onPanUpdate: enabled
              ? (d) => pad.extendStroke(d.localPosition.dx, d.localPosition.dy)
              : null,
          child: CustomPaint(
            painter: _InkPainter(
              strokes: strokes,
              inkColor: scheme.onSurface,
              lineColor: scheme.outlineVariant,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({
    required this.strokes,
    required this.inkColor,
    required this.lineColor,
  });

  final List<InkStroke> strokes;
  final Color inkColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    final middle = size.height / 2;
    canvas.drawLine(Offset(16, middle), Offset(size.width - 16, middle), guide);

    final ink = Paint()
      ..color = inkColor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      final points = stroke.points;
      if (points.length == 1) {
        canvas.drawCircle(
          Offset(points.first.x, points.first.y),
          2.5,
          ink..style = PaintingStyle.fill,
        );
        ink.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(points.first.x, points.first.y);
      for (final p in points.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      canvas.drawPath(path, ink);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      old.strokes != strokes || old.inkColor != inkColor;
}
