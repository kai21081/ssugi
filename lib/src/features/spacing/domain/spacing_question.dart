/// A sentence shown with its spaces removed. The learner puts the spaces back.
class SpacingQuestion {
  SpacingQuestion(this.sentence, this.explanation)
    : letters = sentence.replaceAll(' ', '').split(''),
      correctGaps = _gapsOf(sentence);

  /// The correctly spaced sentence.
  final String sentence;

  /// Why the spaces go where they do.
  final String explanation;

  /// The sentence's characters without spaces.
  final List<String> letters;

  /// Gap `i` is the gap after `letters[i]`. These gaps need a space.
  final Set<int> correctGaps;

  int get gapCount => letters.length - 1;

  /// Renders [letters] with a space after every gap in [gaps].
  String withSpaces(Set<int> gaps) {
    final buffer = StringBuffer();
    for (var i = 0; i < letters.length; i++) {
      buffer.write(letters[i]);
      if (gaps.contains(i)) buffer.write(' ');
    }
    return buffer.toString();
  }

  static Set<int> _gapsOf(String sentence) {
    final gaps = <int>{};
    var index = -1;
    for (final char in sentence.split('')) {
      if (char == ' ') {
        gaps.add(index);
      } else {
        index++;
      }
    }
    return gaps;
  }
}
