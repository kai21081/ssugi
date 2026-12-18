import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Plays recorded audio files.
abstract interface class ClipPlayer {
  Future<void> play(String path, {bool slow = false});
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioClipPlayer implements ClipPlayer {
  final _player = AudioPlayer();

  @override
  Future<void> play(String path, {bool slow = false}) async {
    try {
      await _player.stop();
      await _player.setFilePath(path);
      await _player.setSpeed(slow ? 0.7 : 1.0);
      // play() completes when playback ends; do not wait for it.
      unawaited(_player.play());
    } catch (error) {
      debugPrint('[audio] playback failed: $error');
    }
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}

final clipPlayerProvider = Provider<ClipPlayer>((ref) {
  final player = JustAudioClipPlayer();
  ref.onDispose(player.dispose);
  return player;
});
