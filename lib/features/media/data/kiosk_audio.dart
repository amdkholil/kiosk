import 'package:media_kit/media_kit.dart';

/// Audio prompt kiosk (sukses, ditolak, error). Kegagalan audio tidak boleh
/// menghentikan alur kiosk.
class KioskAudio {
  final Player _player = Player();

  Future<void> play(String asset) async {
    try {
      await _player.stop();
      await _player.open(Media('asset:///$asset'), play: true);
    } catch (_) {
      // Audio opsional.
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
