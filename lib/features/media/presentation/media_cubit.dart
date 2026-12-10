import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/welcome_media_item.dart';
import '../data/carousel_repository.dart';
import '../data/media_uri.dart';
import '../domain/kiosk_player.dart';
import 'media_state.dart';

/// Memutar daftar media sambutan berurutan, hanya saat idle.
///
/// Bila [repository] tersedia, cache lokal dimuat lebih dulu dan sinkronisasi
/// carousel berjalan di background setiap awal jam.
class MediaCubit extends Cubit<MediaState> {
  MediaCubit({
    required List<WelcomeMediaItem> items,
    required this.player,
    this.repository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(MediaState(items: List<WelcomeMediaItem>.unmodifiable(items)));

  final KioskPlayer player;
  final CarouselRepository? repository;
  final DateTime Function() _now;

  Timer? _timer;
  Timer? _syncTimer;
  bool _started = false;
  bool _syncInFlight = false;
  int _playbackToken = 0;
  String? _openedSource;
  MediaKind? _openedKind;

  static const Duration failedDelay = Duration(seconds: 5);
  static const Duration imageDuration = Duration(seconds: 12);

  Object? get videoSurface => player.videoSurface;

  Future<void> start() async {
    if (isClosed || _started) {
      return;
    }
    _started = true;

    final repo = repository;
    if (repo != null) {
      try {
        final cached = await repo.loadCached();
        if (!isClosed && cached.isNotEmpty) {
          _emit(state.copyWith(items: List.unmodifiable(cached), index: 0));
        }
      } catch (_) {
        // Cache belum tersedia; lanjut dengan fallback config.
      }
    }

    if (state.items.isEmpty) {
      _scheduleNextHour();
      unawaited(_syncNow());
      return;
    }

    _emit(state.copyWith(playing: true, failed: false));
    await _openCurrent();
    _schedule();
    _scheduleNextHour();
    unawaited(_syncNow());
  }

  Future<void> play() async {
    if (isClosed || state.items.isEmpty || state.playing) {
      return;
    }
    if (!_started) {
      await start();
      return;
    }
    final item = state.current;
    final needsOpen =
        item != null &&
        (item.kind == MediaKind.image ||
            _openedSource != item.source ||
            _openedKind != item.kind);
    _emit(state.copyWith(playing: true));
    if (needsOpen) {
      await _openCurrent();
    } else {
      await player.play();
    }
    _schedule();
  }

  Future<void> pause() async {
    if (isClosed || !state.playing) {
      return;
    }
    _cancelTimer();
    _emit(state.copyWith(playing: false));
    await player.pause();
  }

  Future<void> next() async {
    if (isClosed || state.items.isEmpty) {
      return;
    }
    _cancelTimer();
    final nextIndex = (state.index + 1) % state.items.length;
    _emit(state.copyWith(index: nextIndex, failed: false));
    await _openCurrent();
    if (state.playing) {
      _schedule();
    }
  }

  Future<void> previous() async {
    if (isClosed || state.items.isEmpty) {
      return;
    }
    _cancelTimer();
    final previousIndex =
        (state.index - 1 + state.items.length) % state.items.length;
    _emit(state.copyWith(index: previousIndex, failed: false));
    await _openCurrent();
    if (state.playing) {
      _schedule();
    }
  }

  Future<void> _openCurrent() async {
    final item = state.current;
    if (item == null) {
      return;
    }
    final token = ++_playbackToken;
    try {
      if (item.kind == MediaKind.image) {
        await player.stop();
        _openedSource = null;
        _openedKind = null;
      } else {
        await player.open(MediaUris.resolve(item.source));
        _openedSource = item.source;
        _openedKind = item.kind;
      }
      if (!isClosed && state.failed) {
        _emit(state.copyWith(failed: false));
      }
    } catch (_) {
      if (!isClosed && token == _playbackToken) {
        _openedSource = null;
        _openedKind = null;
        _emit(state.copyWith(failed: true));
      }
    }
  }

  void _schedule() {
    _cancelTimer();
    final item = state.current;
    if (item == null || !state.playing) {
      return;
    }
    final token = _playbackToken;
    if (state.failed) {
      _timer = Timer(failedDelay, () {
        unawaited(next());
      });
      return;
    }
    if (item.kind == MediaKind.image) {
      final duration = item.duration;
      _timer = Timer(
        duration > Duration.zero ? duration : imageDuration,
        () {
          unawaited(next());
        },
      );
      return;
    }
    unawaited(_waitForVideoCompletion(item, token));
  }

  Future<void> _waitForVideoCompletion(WelcomeMediaItem item, int token) async {
    try {
      await player.waitUntilCompleted();
    } catch (_) {
      return;
    }
    if (isClosed || token != _playbackToken || !state.playing) {
      return;
    }
    final currentItem = state.current;
    if (currentItem == null) {
      return;
    }
    if (currentItem.source != item.source || currentItem.kind != item.kind) {
      return;
    }
    unawaited(next());
  }

  Future<void> _syncNow() async {
    final repo = repository;
    if (repo == null || _syncInFlight || isClosed) {
      return;
    }
    _syncInFlight = true;
    try {
      final updated = await repo.sync();
      if (isClosed || updated.isEmpty) {
        return;
      }
      await _applyItems(updated);
    } catch (_) {
      // Cache lama tetap dipakai.
    } finally {
      _syncInFlight = false;
    }
  }

  Future<void> _applyItems(List<WelcomeMediaItem> items) async {
    if (listEquals(state.items, items)) {
      return;
    }
    final hadItems = state.items.isNotEmpty;
    final wasPlaying = state.playing;
    final current = state.current;
    final newIndex = items.indexWhere(
      (item) => item.source == current?.source && item.kind == current?.kind,
    );
    final keepCurrent = current != null && newIndex >= 0;
    final safeIndex = keepCurrent ? newIndex : 0;
    _emit(
      state.copyWith(
        items: List.unmodifiable(items),
        index: safeIndex,
        failed: false,
      ),
    );

    if (!hadItems) {
      _emit(state.copyWith(playing: true));
      await _openCurrent();
      _schedule();
      return;
    }
    if (wasPlaying && !keepCurrent) {
      await _openCurrent();
      _schedule();
    } else if (wasPlaying && keepCurrent) {
      _playbackToken++;
      _schedule();
    }
  }

  void _scheduleNextHour() {
    final repo = repository;
    if (repo == null) {
      return;
    }
    _syncTimer?.cancel();
    _syncTimer = Timer(untilNextHour(_now()), () {
      unawaited(_syncNow());
      _scheduleNextHour();
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _emit(MediaState next) {
    if (isClosed || next == state) {
      return;
    }
    emit(next);
  }

  @override
  Future<void> close() async {
    _cancelTimer();
    _syncTimer?.cancel();
    _syncTimer = null;
    await repository?.close();
    await player.dispose();
    return super.close();
  }
}

/// Jarak ke awal jam dinding berikutnya.
Duration untilNextHour(DateTime now) {
  final next = DateTime(now.year, now.month, now.day, now.hour + 1);
  final delay = next.difference(now);
  return delay > Duration.zero ? delay : const Duration(hours: 1);
}
