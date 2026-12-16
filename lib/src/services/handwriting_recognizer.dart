import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart'
    as mlkit;

/// A point the user touched, with the time in milliseconds.
@immutable
class InkPoint {
  const InkPoint(this.x, this.y, this.t);

  final double x;
  final double y;
  final int t;
}

/// One pen-down to pen-up movement.
@immutable
class InkStroke {
  const InkStroke(this.points);

  final List<InkPoint> points;

  InkStroke add(InkPoint point) => InkStroke([...points, point]);

  double get minX => points.map((p) => p.x).reduce(_min);
  double get maxX => points.map((p) => p.x).reduce(_max);
  double get minY => points.map((p) => p.y).reduce(_min);
  double get maxY => points.map((p) => p.y).reduce(_max);

  /// The same stroke moved by ([dx], [dy]).
  InkStroke shift(double dx, double dy) =>
      InkStroke([for (final p in points) InkPoint(p.x + dx, p.y + dy, p.t)]);

  static double _min(double a, double b) => a < b ? a : b;
  static double _max(double a, double b) => a > b ? a : b;
}

/// Thrown when handwriting recognition cannot be set up.
class HandwritingUnavailable implements Exception {
  const HandwritingUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Turns handwriting into text candidates.
abstract interface class HandwritingRecognizer {
  /// Makes the recognizer usable (downloads the Korean model if needed).
  /// Returns false when handwriting recognition is not available on this
  /// device; the app then lets the learner check their own writing.
  Future<bool> prepare();

  /// Returns the most likely texts for the handwriting, best first.
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required double width,
    required double height,
  });

  Future<void> close();
}

/// On-device recognition with Google ML Kit (Android and iOS only).
class MlKitHandwritingRecognizer implements HandwritingRecognizer {
  static const _languageCode = 'ko';

  mlkit.DigitalInkRecognizer? _recognizer;

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> prepare() async {
    if (!isSupportedPlatform) {
      debugPrint('[ink] handwriting recognition is not supported here');
      return false;
    }
    final manager = mlkit.DigitalInkRecognizerModelManager();
    final downloaded = await manager.isModelDownloaded(_languageCode);
    debugPrint('[ink] Korean model downloaded: $downloaded');
    if (!downloaded) {
      debugPrint('[ink] downloading the Korean model...');
      final ok = await manager.downloadModel(
        _languageCode,
        isWifiRequired: false,
      );
      debugPrint('[ink] download finished, success: $ok');
      if (!ok) {
        throw const HandwritingUnavailable('한국어 손글씨 모델을 내려받지 못했어요.');
      }
    }
    _recognizer ??= mlkit.DigitalInkRecognizer(languageCode: _languageCode);
    debugPrint('[ink] recognizer ready');
    return true;
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required double width,
    required double height,
  }) async {
    final recognizer = _recognizer;
    if (recognizer == null || strokes.isEmpty) return const [];

    final ink = mlkit.Ink()
      ..strokes = [
        for (final stroke in strokes)
          mlkit.Stroke()
            ..points = [
              for (final p in stroke.points)
                mlkit.StrokePoint(x: p.x, y: p.y, t: p.t),
            ],
      ];
    debugPrint('[ink] recognizing ${strokes.length} strokes');
    final candidates = await recognizer.recognize(
      ink,
      context: mlkit.DigitalInkRecognitionContext(
        preContext: '',
        writingArea: mlkit.WritingArea(width: width, height: height),
      ),
    );
    debugPrint('[ink] candidates: ${[for (final c in candidates) c.text]}');
    return [for (final c in candidates) c.text];
  }

  @override
  Future<void> close() async {
    await _recognizer?.close();
    _recognizer = null;
  }
}

final handwritingRecognizerProvider = Provider<HandwritingRecognizer>((ref) {
  final recognizer = MlKitHandwritingRecognizer();
  ref.onDispose(recognizer.close);
  return recognizer;
});

/// Whether automatic handwriting checking is ready. Loading while the Korean
/// model downloads; false (or an error) means the learner checks by eye.
///
/// Automatic retry is off: a failed download is shown at once, and the
/// screen offers a retry button.
final handwritingReadyProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.watch(handwritingRecognizerProvider).prepare();
  } catch (error) {
    debugPrint('[ink] setup failed: $error');
    rethrow;
  }
}, retry: (retryCount, error) => null);
