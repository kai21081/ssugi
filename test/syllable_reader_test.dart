import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/features/dictation/application/syllable_reader.dart';
import 'package:ssugi/src/features/dictation/domain/syllable_segmenter.dart';
import 'package:ssugi/src/services/handwriting_recognizer.dart';

InkStroke line(double x1, double y1, double x2, double y2) =>
    InkStroke([InkPoint(x1, y1, 0), InkPoint(x2, y2, 1)]);

/// A fake recognizer: knows which named strokes make which text.
Future<String?> Function(List<InkStroke>) reader(
  Map<InkStroke, String> names,
  Map<String, String> readings,
) => (strokes) async {
  final key = ([for (final s in strokes) names[s]!]..sort()).join('+');
  return readings[key] ?? '??';
};

void main() {
  group('하늘 (screenshot shapes)', () {
    final hDot = line(150, 700, 215, 850);
    final hBar = line(125, 905, 285, 865);
    final hCircle = line(145, 880, 300, 1050);
    final aStem = line(390, 740, 425, 1080);
    // ㅏ's short stroke reaches under the ㅡ of 늘.
    final aStroke = line(395, 920, 545, 845);
    final nieun = line(555, 730, 700, 915);
    final eu = line(505, 975, 770, 880);
    final rieul = line(570, 970, 780, 1135);
    final strokes = [hDot, hBar, hCircle, aStem, aStroke, nieun, eu, rieul];

    test('ㅏ and its short stroke form one column, apart from 늘', () {
      expect(columnClusters(strokes), [
        [hDot, hBar, hCircle],
        [aStem, aStroke],
        [nieun, eu, rieul],
      ]);
    });

    test('reads 하 | 늘', () async {
      final names = {
        hDot: 'h1',
        hBar: 'h2',
        hCircle: 'h3',
        aStem: 'a1',
        aStroke: 'a2',
        nieun: 'n1',
        eu: 'n2',
        rieul: 'n3',
      };
      final result = await readSyllables(
        strokes: strokes,
        expectedCount: 2,
        read: reader(names, {
          'h1+h2+h3': 'ㅎ',
          'a1+a2': 'ㅏ',
          'n1+n2+n3': '늘',
          'a1+a2+h1+h2+h3': '하',
          'a1+a2+n1+n2+n3': 'ㅏ늘',
        }),
      );
      expect(result!.text, '하늘');
      expect(result.boxes, hasLength(2));
    });
  });

  test('고양이: the ㅇ|ㅣ of 이 stays together', () async {
    final go = line(90, 760, 345, 1010);
    final yangLeft = line(390, 775, 470, 895);
    final yangStem = line(535, 720, 550, 900);
    final yangCircle = line(480, 890, 610, 1005);
    final ieung = line(645, 740, 800, 910);
    final iStem = line(805, 675, 845, 1125);
    final strokes = [go, yangLeft, yangStem, yangCircle, ieung, iStem];
    final names = {
      go: 'g',
      yangLeft: 'y1',
      yangStem: 'y2',
      yangCircle: 'y3',
      ieung: 'i1',
      iStem: 'i2',
    };
    final result = await readSyllables(
      strokes: strokes,
      expectedCount: 3,
      read: reader(names, {
        'g': '고',
        'y1+y2+y3': '양',
        'i1': 'ㅇ',
        'i2': 'l',
        'i1+i2': '이',
        'i1+i2+y1+y2+y3': '양이',
        'i1+y1+y2+y3': '양ㅇ',
      }),
    );
    expect(result!.text, '고양이');
  });

  test('a misspelled syllable is still read as written', () async {
    final nieun = line(205, 730, 350, 955);
    final iStem = line(345, 795, 365, 1050);
    final mu = line(415, 735, 615, 1120);
    final names = {nieun: 'n', iStem: 'i', mu: 'm'};
    final result = await readSyllables(
      strokes: [nieun, iStem, mu],
      expectedCount: 2,
      read: reader(names, {
        'n': 'ㄴ',
        'i': 'l',
        'i+n': '니',
        'm': '무',
        'i+m': 'ㅣ무',
        'i+m+n': '나무',
      }),
    );
    expect(result!.text, '니무');
  });

  test('more complete syllables beat fewer boxes', () async {
    final a = line(0, 0, 50, 10);
    final b = line(100, 0, 150, 10);
    final names = {a: 'a', b: 'b'};
    // "가나" (two boxes) and "각" (one box) are both made of complete
    // syllables; more of them wins.
    final result = await readSyllables(
      strokes: [a, b],
      expectedCount: 2,
      read: reader(names, {'a': '가', 'b': '나', 'a+b': '각'}),
    );
    expect(result!.text, '가나');
  });

  test(
    'a lone letter box loses even to a box that is not a syllable',
    () async {
      final a = line(0, 0, 100, 100);
      final b = line(150, 0, 250, 100);
      final names = {a: 'a', b: 'b'};
      final result = await readSyllables(
        strokes: [a, b],
        expectedCount: 2,
        read: reader(names, {'a': '가', 'b': 'ㄴ', 'a+b': '간?'}),
      );
      expect(result!.text, '간?');
    },
  );

  test('isHangulSyllable', () {
    expect(isHangulSyllable('가'), isTrue);
    expect(isHangulSyllable('힣'), isTrue);
    expect(isHangulSyllable('ㄴ'), isFalse);
    expect(isHangulSyllable('l'), isFalse);
    expect(isHangulSyllable('가나'), isFalse);
  });

  test('nothing written reads as nothing', () async {
    expect(
      await readSyllables(
        strokes: const [],
        expectedCount: 2,
        read: (_) async => '가',
      ),
      isNull,
    );
  });
}
