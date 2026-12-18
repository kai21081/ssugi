enum DictationLevel {
  basic('기초 낱말', '받침이 적은 쉬운 낱말'),
  batchim('받침 낱말', '겹받침, 소리와 다른 받침');

  const DictationLevel(this.label, this.description);

  final String label;
  final String description;
}

/// Where a 받아쓰기 session gets its words.
sealed class DictationSource {
  const DictationSource();

  String get label;
}

/// The app's own word list for [level].
final class LevelSource extends DictationSource {
  const LevelSource(this.level);

  final DictationLevel level;

  @override
  String get label => level.label;

  @override
  bool operator ==(Object other) =>
      other is LevelSource && other.level == level;

  @override
  int get hashCode => level.hashCode;
}

/// Words from the learner's recordings: one recording, or all of them when
/// [recordingId] is null.
final class RecordingSource extends DictationSource {
  const RecordingSource([this.recordingId]);

  final String? recordingId;

  @override
  String get label => '내 녹음';

  @override
  bool operator ==(Object other) =>
      other is RecordingSource && other.recordingId == recordingId;

  @override
  int get hashCode => Object.hash(RecordingSource, recordingId);
}

/// A word to listen to and write down.
class DictationItem {
  const DictationItem(
    this.answer, {
    this.context,
    this.audioPath,
    this.contextAudioPath,
  });

  /// What the learner should write.
  final String answer;

  /// A sentence that uses the answer, read aloud as a hint for words that
  /// sound alike (for example 같이 and 가치).
  final String? context;

  /// A recording of the word itself, played instead of text-to-speech.
  final String? audioPath;

  /// A recording of the sentence the word was taken from, played by
  /// 문장으로 듣기 instead of reading [context] aloud.
  final String? contextAudioPath;

  bool get hasContext => context != null || contextAudioPath != null;
}
