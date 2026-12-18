import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/speech_transcriber.dart';
import '../data/recording_store.dart';
import '../domain/recording.dart';

/// The saved recordings, newest first.
class RecordingsController extends AsyncNotifier<List<Recording>> {
  @override
  Future<List<Recording>> build() async {
    final recordings = await ref.read(recordingStoreProvider).load();
    return recordings..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  RecordingStore get _store => ref.read(recordingStoreProvider);

  /// Adds a new recording and works out what it says.
  Future<void> add({required String id, required String path}) async {
    final recording = Recording(
      id: id,
      path: path,
      createdAt: DateTime.now(),
      transcribing: true,
    );
    await _update((list) => [recording, ...list]);

    final text = await ref.read(speechTranscriberProvider).transcribe(path);
    if (!ref.mounted) return;
    await _change(id, (r) => r.copyWith(text: () => text, transcribing: false));
  }

  /// Sets what the recording says, when recognition got it wrong or could
  /// not run.
  Future<void> setText(String id, String text) {
    final trimmed = text.trim();
    return _change(
      id,
      (r) => r.copyWith(text: () => trimmed.isEmpty ? null : trimmed),
    );
  }

  Future<void> delete(String id) async {
    final list = await future;
    final recording = list.where((r) => r.id == id).firstOrNull;
    if (recording == null) return;
    await _store.deleteAudio(recording);
    await _update((list) => [...list.where((r) => r.id != id)]);
  }

  Future<void> _change(String id, Recording Function(Recording) change) =>
      _update((list) => [for (final r in list) r.id == id ? change(r) : r]);

  Future<void> _update(List<Recording> Function(List<Recording>) change) async {
    final next = change(await future);
    state = AsyncData(next);
    await _store.save(next);
  }
}

final recordingsProvider =
    AsyncNotifierProvider<RecordingsController, List<Recording>>(
      RecordingsController.new,
    );
