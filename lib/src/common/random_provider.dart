import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Source of randomness for shuffling questions. Override it in tests.
final randomProvider = Provider<Random>((ref) => Random());

/// Returns a shuffled copy of [items], limited to [count] items.
List<T> pickRandom<T>(List<T> items, int count, Random random) {
  final copy = [...items]..shuffle(random);
  return copy.take(count).toList();
}
