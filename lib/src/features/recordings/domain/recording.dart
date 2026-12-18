/// Something recorded by the learner or a parent: a word, a sentence, or a
/// bit of a song played from a speaker.
class Recording {
  const Recording({
    required this.id,
    required this.path,
    required this.createdAt,
    this.text,
    this.transcribing = false,
  });

  final String id;

  /// Full path of the audio file. Only the file name is stored, because the
  /// app's folder can move between installs.
  final String path;
  final DateTime createdAt;

  /// What is said in the recording: from speech recognition, or typed.
  final String? text;

  /// Speech recognition is still working on [text]. Not stored.
  final bool transcribing;

  String get fileName => path.split('/').last;

  /// The words that 받아쓰기 can ask for.
  List<String> get words => practiceWords(text ?? '');

  Recording copyWith({String? Function()? text, bool? transcribing}) =>
      Recording(
        id: id,
        path: path,
        createdAt: createdAt,
        text: text != null ? text() : this.text,
        transcribing: transcribing ?? this.transcribing,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'file': fileName,
    'createdAt': createdAt.toIso8601String(),
    'text': text,
  };

  static Recording fromJson(Map<String, Object?> json, String directory) =>
      Recording(
        id: json['id']! as String,
        path: '$directory/${json['file']}',
        createdAt: DateTime.parse(json['createdAt']! as String),
        text: json['text'] as String?,
      );
}

final _hangulOnly = RegExp(r'^[가-힣]+$');
final _edgePunctuation = RegExp(r'^[^가-힣0-9A-Za-z]+|[^가-힣0-9A-Za-z]+$');

/// The 어절 (space-separated words, with their particles and endings, as
/// they are said) of [sentence] that can be written by hand: Hangul only,
/// no repeats. Words with digits or Latin letters are left out, because the
/// recognizer may write 3 for 셋 or 세.
///
/// Whole 어절 are used, never a stem cut from one: 사과를 stays 사과를.
List<String> practiceWords(String sentence) {
  final words = <String>[];
  for (final raw in sentence.split(RegExp(r'\s+'))) {
    final word = raw.replaceAll(_edgePunctuation, '');
    if (_hangulOnly.hasMatch(word) && !words.contains(word)) words.add(word);
  }
  return words;
}
