// Helpers for comparing Korean answers.

final _ignored = RegExp(
  r'[\s.,!?~·"'
  "'"
  r'()\[\]-]',
);

/// Removes whitespace and punctuation so that only the letters are compared.
String normalizeLetters(String text) => text.replaceAll(_ignored, '');

/// True when [written] has the same letters as [answer], ignoring spaces and
/// punctuation.
bool sameLetters(String written, String answer) =>
    normalizeLetters(written) == normalizeLetters(answer);
