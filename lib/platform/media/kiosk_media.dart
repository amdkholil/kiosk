import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class KioskMedia {
  final Player _videoPlayer = Player();
  final Player _audioPlayer = Player();

  VideoController? _videoController;
  bool _initialized = false;

  VideoController? get videoController => _videoController;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    try {
      _videoController = VideoController(_videoPlayer);
      await _videoPlayer.setVolume(0);
      await _videoPlayer.setPlaylistMode(PlaylistMode.loop);
      await _videoPlayer.open(
        Media('asset:///assets/video/intro.mp4'),
        play: false,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
      _videoController = null;
    }
  }

  Future<void> playWelcome() async {
    await initialize();
    if (_videoController == null) {
      return;
    }
    try {
      await _videoPlayer.play();
    } catch (_) {
      // Poster fallback tetap tampil jika playback gagal.
    }
  }

  Future<void> pauseWelcome() async {
    if (!_initialized) {
      return;
    }
    try {
      await _videoPlayer.pause();
    } catch (_) {
      // abaikan
    }
  }

  Future<void> playAudio(String asset) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.open(
        Media('asset:///$asset'),
        play: true,
      );
    } catch (_) {
      // Audio opsional; jangan hentikan alur kiosk.
    }
  }

  Future<void> dispose() async {
    await _videoPlayer.dispose();
    await _audioPlayer.dispose();
  }
}
