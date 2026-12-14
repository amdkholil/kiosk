import 'dart:io';

import 'github_releases_client.dart';

/// Peluncur installer: jalankan setup detached lalu keluar dari aplikasi.
///
/// `ProcessRunner` dan `exiter` dapat diganti di test agar tidak benar-benar
/// menjalankan proses atau keluar.
class UpdateLauncher {
  UpdateLauncher({ProcessRunner? runner, ExitHandler? exiter})
    : _runner = runner ?? _spawnDetached,
      _exiter = exiter ?? exit;

  final ProcessRunner _runner;
  final ExitHandler _exiter;

  static Future<void> _spawnDetached(
    String executable,
    List<String> arguments, {
    ProcessStartMode mode = ProcessStartMode.detached,
  }) async {
    await Process.start(executable, arguments, mode: mode);
  }

  Future<void> launchAndExit(String installerPath) async {
    final file = File(installerPath);
    if (!await file.exists()) {
      throw UpdateException('File installer tidak ditemukan.');
    }
    await _runner(installerPath, const <String>[], mode: ProcessStartMode.detached);
    _exiter(0);
  }
}

typedef ProcessRunner =
    Future<void> Function(
      String executable,
      List<String> arguments, {
      ProcessStartMode mode,
    });

typedef ExitHandler = Never Function(int code);
