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
  FakeRecognizer({
    this.available = true,
    this.failSetup = false,
    this.prepareDelay = Duration.zero,
  });

  final bool available;
  final bool failSetup;
  final Duration prepareDelay;

  /// What [recognize] returns, unless [respond] is set.
  List<String> candidates = const [];

  /// Answers each [recognize] call based on the strokes it gets.
  List<String> Function(List<InkStroke> strokes)? respond;

  @override
  Future<bool> prepare() async {
    await Future<void>.delayed(prepareDelay);
    if (failSetup) throw const HandwritingUnavailable('setup failed');
    return available;
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required double width,
    required double height,
  }) async => respond?.call(strokes) ?? candidates;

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
