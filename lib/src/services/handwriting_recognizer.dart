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
    if (!isSupportedPlatform) return false;
    final manager = mlkit.DigitalInkRecognizerModelManager();
    final downloaded = await manager.isModelDownloaded(_languageCode);
    if (!downloaded) {
      final ok = await manager.downloadModel(
        _languageCode,
        isWifiRequired: false,
      );
      if (!ok) return false;
    }
    _recognizer ??= mlkit.DigitalInkRecognizer(languageCode: _languageCode);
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
    final candidates = await recognizer.recognize(
      ink,
      context: mlkit.DigitalInkRecognitionContext(
        preContext: '',
        writingArea: mlkit.WritingArea(width: width, height: height),
      ),
    );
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
final handwritingReadyProvider = FutureProvider<bool>((ref) {
  return ref.watch(handwritingRecognizerProvider).prepare();
});
