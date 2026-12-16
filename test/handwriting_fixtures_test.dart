import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/common/text_normalizer.dart';
import 'package:ssugi/src/features/dictation/application/syllable_reader.dart';
import 'package:ssugi/src/features/dictation/domain/syllable_segmenter.dart';
import 'package:ssugi/src/features/dictation/presentation/dictation_controller.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';

/// Real handwriting from the app, rebuilt from screenshots, with the
/// syllable each stroke belongs to.
class Sample {
  Sample(this.name, Map<String, dynamic> json)
    : answer = json['answer'] as String,
      written = json['written'] as String,
      strokes = [
        for (final s in json['strokes'] as List)
          InkStroke([
            for (final p in s as List)
              InkPoint(
                (p[0] as num).toDouble(),
                (p[1] as num).toDouble(),
                p[2] as int,
              ),
          ]),
      ] {
    final labels = (json['syllableOfStroke'] as List).cast<int>();
    syllableOf = {
      for (var i = 0; i < strokes.length; i++) strokes[i]: labels[i],
    };
  }

  final String name;
  final String answer;

  /// What was actually written (may be misspelled).
  final String written;
  final List<InkStroke> strokes;
  late final Map<InkStroke, int> syllableOf;

  int get syllables => written.length;

  /// Which syllables these strokes come from.
  Set<int> labelsOf(List<InkStroke> box) => {
    for (final s in box) syllableOf[s]!,
  };

  /// A recognizer that reads perfectly: a whole syllable reads as itself,
  /// part of one as a lone letter, and a mix of syllables as several
  /// letters.
  Future<String?> idealRead(List<InkStroke> box) async {
    final labels = labelsOf(box);
    if (labels.length > 1) return 'ㄱㅏ';
    final label = labels.single;
    final whole = syllableOf.values.where((l) => l == label).length;
    return box.length == whole ? written[label] : 'ㅇ';
  }
}

List<Sample> loadSamples() {
  final files =
      Directory('test/fixtures/handwriting')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final file in files)
      Sample(
        file.uri.pathSegments.last,
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      ),
  ];
}

void main() {
  final samples = loadSamples();

  test('all four samples are present', () {
    expect(
      samples.map((s) => s.written),
      unorderedEquals(['하늘', '시게', '니무', '고양이']),
    );
  });

  for (final sample in samples) {
    group('${sample.written} (${sample.name})', () {
      test('no column mixes two syllables', () {
        for (final column in columnClusters(sample.strokes)) {
          expect(sample.labelsOf(column), hasLength(1));
        }
      });

      test('reading box by box gives what was written', () async {
        final result = await readSyllables(
          strokes: sample.strokes,
          expectedCount: syllableCount(sample.answer),
          read: sample.idealRead,
        );
        expect(result!.text, sample.written);
        expect(
          [for (final box in result.boxes) sample.labelsOf(box)],
          [
            for (var i = 0; i < sample.syllables; i++) {i},
          ],
        );
        expect(
          sameLetters(result.text, sample.answer),
          sample.written == sample.answer,
        );
      });
    });
  }
}
