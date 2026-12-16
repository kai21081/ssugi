import 'package:flutter_test/flutter_test.dart';
import 'package:ssugi/src/common/text_normalizer.dart';

void main() {
  test('ignores spaces and punctuation', () {
    expect(sameLetters('책을읽어요', '책을 읽어요.'), isTrue);
    expect(sameLetters(' 같 이 ', '같이'), isTrue);
  });

  test('detects different letters', () {
    expect(sameLetters('가치', '같이'), isFalse);
    expect(sameLetters('깨끗히', '깨끗이'), isFalse);
  });
}
