import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/handwriting_recognizer.dart';

/// The strokes drawn on the writing pad.
class HandwritingPadController extends Notifier<List<InkStroke>> {
  @override
  List<InkStroke> build() => const [];

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  void startStroke(double x, double y) {
    state = [
      ...state,
      InkStroke([InkPoint(x, y, _now())]),
    ];
  }

  void extendStroke(double x, double y) {
    if (state.isEmpty) return startStroke(x, y);
    state = [
      ...state.sublist(0, state.length - 1),
      state.last.add(InkPoint(x, y, _now())),
    ];
  }

  void undo() {
    if (state.isEmpty) return;
    state = state.sublist(0, state.length - 1);
  }

  void clear() => state = const [];
}

final handwritingPadProvider =
    NotifierProvider.autoDispose<HandwritingPadController, List<InkStroke>>(
      HandwritingPadController.new,
    );
