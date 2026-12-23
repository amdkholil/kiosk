/// Port pemutar media agar `MediaCubit` bisa diuji tanpa media_kit.
abstract class KioskPlayer {
  /// Permukaan video (mis. `VideoController`) atau null bila tidak tersedia.
  Object? get videoSurface;

  Future<void> open(String uri, {bool play = true});

  Future<void> play();

  Future<void> pause();

  Future<void> stop();

  /// Selesai bila media yang sedang diputar mencapai akhir atau [cancel]
  /// selesai (dibatalkan oleh pemanggil).
  Future<void> waitUntilCompleted({Future<void>? cancel});

  Future<void> dispose();
}
