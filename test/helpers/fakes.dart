import 'dart:math';

import 'package:flutter_riverpod/misc.dart';
import 'package:ssugi/src/common/random_provider.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';
import 'package:ssugi/src/services/tts_service.dart';

class FakeTts implements TtsService {
  FakeTts({this.hasKorean = true});

  final bool hasKorean;
  final spoken = <String>[];

  @override
  Future<bool> prepare() async => hasKorean;

  @override
  Future<void> speak(String text, {bool slow = false}) async =>
      spoken.add(text);

  @override
  Future<void> stop() async {}
}

class FakeRecognizer implements HandwritingRecognizer {
  FakeRecognizer({this.available = true});

  final bool available;

  /// What the next call to [recognize] returns.
  List<String> candidates = const [];

  @override
  Future<bool> prepare() async => available;

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required double width,
    required double height,
  }) async => candidates;

  @override
  Future<void> close() async {}
}

List<Override> fakeOverrides({FakeTts? tts, FakeRecognizer? recognizer}) => [
  randomProvider.overrideWithValue(Random(1)),
  ttsServiceProvider.overrideWithValue(tts ?? FakeTts()),
  handwritingRecognizerProvider.overrideWithValue(
    recognizer ?? FakeRecognizer(),
  ),
];
