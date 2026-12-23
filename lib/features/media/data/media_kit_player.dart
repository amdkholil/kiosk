import 'dart:async';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../domain/kiosk_player.dart';

/// Implementasi [KioskPlayer] memakai media_kit (libmpv).
class MediaKitPlayer implements KioskPlayer {
  Player? _player;
  VideoController? _controller;

  @override
  Object? get videoSurface => _controller;

  Future<Player> _ensure() async {
    final existing = _player;
    if (existing != null) {
      return existing;
    }
    final player = Player();
    _player = player;
    _controller = VideoController(player);
    await player.setVolume(0);
    return player;
  }

  @override
  Future<void> open(String uri, {bool play = true}) async {
    final player = await _ensure();
    await player.open(Media(uri), play: play);
  }

  @override
  Future<void> play() async {
    await _player?.play();
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
  }

  @override
  Future<void> waitUntilCompleted({Future<void>? cancel}) async {
    final player = await _ensure();
    final completer = Completer<void>();
    late final StreamSubscription<bool> subscription;
    void finish() {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }

    subscription = player.stream.completed.listen((completed) {
      if (completed) {
        finish();
      }
    }, onError: (_, __) => finish());
    if (cancel != null) {
      cancel.then((_) => finish());
    }
    try {
      await completer.future;
    } finally {
      await subscription.cancel();
    }
  }

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    _controller = null;
    await player?.dispose();
  }
}
