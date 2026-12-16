enum DictationLevel {
  basic('기초 낱말', '받침이 적은 쉬운 낱말'),
  batchim('받침 낱말', '겹받침, 소리와 다른 받침'),
  sentence('짧은 문장', '띄어 쓰는 짧은 문장');

  const DictationLevel(this.label, this.description);

  final String label;
  final String description;
}

/// A word or sentence to listen to and write down.
class DictationItem {
  const DictationItem(this.answer, {this.context});

  /// What the learner should write.
  final String answer;

  /// A sentence that uses the answer, read aloud as a hint for words that
  /// sound alike (for example 같이 and 가치).
  final String? context;
}
