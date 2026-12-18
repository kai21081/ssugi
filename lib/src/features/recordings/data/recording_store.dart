import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/recording.dart';

/// Keeps recordings on the device: audio files plus a JSON list.
/// Nothing is uploaded.
abstract interface class RecordingStore {
  /// Where to record a new audio file for [id].
  Future<String> audioPathFor(String id);

  Future<List<Recording>> load();
  Future<void> save(List<Recording> recordings);
  Future<void> deleteAudio(Recording recording);
}

class FileRecordingStore implements RecordingStore {
  Future<Directory>? _directory;

  Future<Directory> get _dir => _directory ??= () async {
    final documents = await getApplicationDocumentsDirectory();
    final dir = Directory('${documents.path}/recordings');
    await dir.create(recursive: true);
    return dir;
  }();

  Future<File> get _index async => File('${(await _dir).path}/recordings.json');

  @override
  Future<String> audioPathFor(String id) async =>
      '${(await _dir).path}/$id.m4a';

  @override
  Future<List<Recording>> load() async {
    final index = await _index;
    if (!await index.exists()) return [];
    final dir = (await _dir).path;
    final list = jsonDecode(await index.readAsString()) as List<Object?>;
    return [
      for (final item in list)
        Recording.fromJson((item! as Map).cast<String, Object?>(), dir),
    ];
  }

  @override
  Future<void> save(List<Recording> recordings) async {
    final index = await _index;
    await index.writeAsString(
      jsonEncode([for (final r in recordings) r.toJson()]),
    );
  }

  @override
  Future<void> deleteAudio(Recording recording) async {
    final file = File(recording.path);
    if (await file.exists()) await file.delete();
  }
}

final recordingStoreProvider = Provider<RecordingStore>(
  (ref) => FileRecordingStore(),
);
