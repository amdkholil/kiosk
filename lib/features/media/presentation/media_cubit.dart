import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../../core/config/welcome_media_item.dart';
import '../data/media_uri.dart';
import '../domain/kiosk_player.dart';
import 'media_state.dart';

/// Memutar daftar media sambutan berurutan, hanya saat idle.
class MediaCubit extends Cubit<MediaState> {
  MediaCubit({
    required List<WelcomeMediaItem> items,
    required this.player,
  }) : super(MediaState(items: List<WelcomeMediaItem>.unmodifiable(items)));

  final KioskPlayer player;

  Timer? _timer;
  bool _started = false;

  static const Duration failedDelay = Duration(seconds: 5);

  Object? get videoSurface => player.videoSurface;

  Future<void> start() async {
    if (isClosed || _started) {
      return;
    }
    _started = true;
    if (state.items.isEmpty) {
      return;
    }
    _emit(state.copyWith(playing: true, failed: false));
    await _openCurrent();
    _schedule();
  }

  Future<void> play() async {
    if (isClosed || state.items.isEmpty || state.playing) {
      return;
    }
    if (!_started) {
      await start();
      return;
    }
    _emit(state.copyWith(playing: true));
    await player.play();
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
    final nextIndex = (state.index + 1) % state.items.length;
    _emit(state.copyWith(index: nextIndex, failed: false));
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
    try {
      await player.open(MediaUris.resolve(item.source));
      if (!isClosed && state.failed) {
        _emit(state.copyWith(failed: false));
      }
    } catch (_) {
      if (!isClosed) {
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
    _timer = Timer(
      state.failed ? failedDelay : item.duration,
      () {
        unawaited(next());
      },
    );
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
    await player.dispose();
    return super.close();
  }
}
