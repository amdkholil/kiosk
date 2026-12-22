import 'dart:io';

import 'kiosk_file_logger.dart';

typedef ProcessStarter =
    Future<void> Function(String executable, List<String> arguments);

/// Membuka file log harian terbaru dengan aplikasi default OS.
///
/// Jika belum ada file log, folder log dibuka supaya pengguna tetap bisa
/// memeriksa atau membuat log. [starter] dapat diinjeksi untuk test.
Future<void> openLatestLog({
  Directory? directory,
  bool? isWindows,
  ProcessStarter? starter,
}) async {
  final logger = KioskFileLogger(directory: directory);
  final target = logger.directory;
  if (!target.existsSync()) {
    target.createSync(recursive: true);
  }
  final latest = logger.latestLogFile();
  final windows = isWindows ?? Platform.isWindows;
  final launch = starter ?? _startDetached;

  if (latest != null) {
    if (windows) {
      await launch('cmd.exe', <String>['/c', 'start', '', latest.path]);
    } else {
      await launch('xdg-open', <String>[latest.path]);
    }
    return;
  }
  if (windows) {
    await launch('explorer.exe', <String>[target.path]);
  } else {
    await launch('xdg-open', <String>[target.path]);
  }
}

Future<void> _startDetached(String executable, List<String> arguments) async {
  await Process.start(
    executable,
    arguments,
    mode: ProcessStartMode.detached,
  );
}
