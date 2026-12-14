import 'app_version.dart';

/// Fase alur update manual dari halaman setting.
enum UpdatePhase {
  /// Belum ada pemeriksaan pada sesi ini.
  idle,

  /// Memeriksa versi terbaru.
  checking,

  /// Versi bawaan sudah terbaru.
  upToDate,

  /// Versi baru tersedia, menunggu aksi operator.
  available,

  /// Mengunduh installer.
  downloading,

  /// Memverifikasi checksum.
  verifying,

  /// Siap diluncurkan (atau sudah diluncurkan).
  ready,

  /// Gagal dengan pesan yang dapat ditampilkan.
  failed,
}

/// Info rilis terbaru dari sumber update.
class UpdateRelease {
  const UpdateRelease({
    required this.version,
    required this.notes,
    required this.installerUrl,
    required this.installerSize,
    required this.checksumUrl,
  });

  final AppVersion version;

  /// Catatan rilis (body GitHub release), boleh kosong.
  final String notes;
  final Uri installerUrl;
  final int installerSize;
  final Uri checksumUrl;
}

/// Snapshot status update untuk UI setting.
class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.current,
    this.release,
    this.progress = 0,
    this.message,
  });

  final UpdatePhase phase;
  final AppVersion? current;
  final UpdateRelease? release;

  /// 0..1 saat downloading.
  final double progress;
  final String? message;

  bool get canCheck =>
      phase == UpdatePhase.idle ||
      phase == UpdatePhase.upToDate ||
      phase == UpdatePhase.failed;

  bool get canInstall =>
      phase == UpdatePhase.available || phase == UpdatePhase.failed;

  UpdateState copyWith({
    UpdatePhase? phase,
    AppVersion? current,
    UpdateRelease? release,
    double? progress,
    String? message,
  }) {
    return UpdateState(
      phase: phase ?? this.phase,
      current: current ?? this.current,
      release: release ?? this.release,
      progress: progress ?? this.progress,
      message: message ?? this.message,
    );
  }
}
