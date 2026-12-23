import 'dart:io';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/network/kiosk_http_client.dart';
import '../../../features/kiosk/data/crm/dio_transport.dart';
import '../domain/app_version.dart';
import '../domain/update_status.dart';
import 'github_releases_client.dart';
import 'update_downloader.dart';
import 'update_launcher.dart';

/// Orkestrasi update aplikasi untuk halaman setting.
///
/// Dibuat sekali di composition root; halaman Config memakainya lewat
/// state lokal (cek → download → verifikasi → luncurkan).
class UpdaterService {
  UpdaterService({
    required this.repo,
    GithubReleasesClient? client,
    UpdateDownloader? downloader,
    UpdateLauncher? launcher,
    Dio? dio,
    bool skipTlsVerify = false,
    Future<AppVersion?> Function()? currentVersionOverride,
    bool? supportedOverride,
  })  : _currentVersionOverride = currentVersionOverride,
        _supportedOverride = supportedOverride,
       _client =
           client ??
           GithubReleasesClient(
             transport: DioTransport(
               connectTimeout: _connectTimeout,
               skipTlsVerify: skipTlsVerify,
             ),
             repo: repo,
           ),
       _downloader =
           downloader ??
           UpdateDownloader(
             dio: dio ?? createKioskDio(skipTlsVerify: skipTlsVerify),
           ),
       _launcher = launcher ?? UpdateLauncher();

  static const Duration _connectTimeout = Duration(seconds: 15);

  /// `owner/name` GitHub tempat rilis dipublish.
  final String repo;

  final GithubReleasesClient _client;
  final UpdateDownloader _downloader;
  final UpdateLauncher _launcher;
  final Future<AppVersion?> Function()? _currentVersionOverride;
  final bool? _supportedOverride;

  /// Update otomatis hanya didukung di Windows (ada artifact setup exe).
  bool get isSupported => _supportedOverride ?? Platform.isWindows;

  /// Versi aplikasi berjalan. `null` bila tidak dapat dibaca (test/dev).
  Future<AppVersion?> currentVersion() async {
    final override = _currentVersionOverride;
    if (override != null) {
      return override();
    }
    try {
      final info = await PackageInfo.fromPlatform();
      final build = int.tryParse(info.buildNumber) ?? 0;
      return AppVersion.tryParse('${info.version}+$build');
    } catch (_) {
      return null;
    }
  }

  /// Periksa rilis terbaru. Mengembalikan rilis bila lebih baru dari
  /// [current], atau null bila sudah terbaru.
  Future<UpdateRelease?> checkForUpdate(AppVersion current) async {
    final release = await _client.latest();
    if (release.version > current) {
      return release;
    }
    return null;
  }

  Future<File> downloadRelease(
    UpdateRelease release, {
    void Function(int received, int total)? onProgress,
  }) {
    final fileName = release.installerUrl.pathSegments.lastOrNull;
    return _downloader.download(
      url: release.installerUrl,
      fileName: fileName == null || fileName.isEmpty
          ? 'kiosk-update.exe'
          : fileName,
      onProgress: onProgress,
    );
  }

  Future<bool> verifyRelease(UpdateRelease release, File file) {
    return _downloader.downloadChecksumAndVerify(
      checksumUrl: release.checksumUrl,
      file: file,
    );
  }

  Future<void> installRelease(File file) {
    return _launcher.launchAndExit(file.path);
  }

  void close() {
    final transport = _client.transport;
    if (transport is DioTransport) {
      transport.close();
    }
    _downloader.close();
  }
}
