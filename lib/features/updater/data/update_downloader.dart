import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

/// Mengunduh installer ke folder temp dan memverifikasi SHA256-nya.
///
/// Checksum diambil dari URL checksum rilis (format `<hash>  <nama-file>`,
/// seperti keluaran `sha256sum`), lalu dibandingkan dengan digest file
/// yang diunduh memakai hash streaming agar RAM tetap kecil.
class UpdateDownloader {
  UpdateDownloader({Dio? dio, Directory? tempDirectory})
    : _dio = dio ?? Dio(),
      _tempDirectory = tempDirectory;

  final Dio _dio;
  final Directory? _tempDirectory;

  Future<Directory> _workDirectory() async {
    final base = _tempDirectory ?? Directory.systemTemp;
    final directory = Directory(
      '${base.path}${Platform.pathSeparator}kiosk_update',
    );
    await directory.create(recursive: true);
    return directory;
  }

  Future<File> download({
    required Uri url,
    required String fileName,
    void Function(int received, int total)? onProgress,
  }) async {
    final directory = await _workDirectory();
    final target = File('${directory.path}${Platform.pathSeparator}$fileName');
    if (await target.exists()) {
      await target.delete();
    }
    await _dio.download(
      url.toString(),
      target.path,
      deleteOnError: true,
      onReceiveProgress: onProgress,
      options: Options(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(minutes: 5),
      ),
    );
    return target;
  }

  /// Ambil teks checksum lalu verifikasi [file] terhadapnya.
  /// Mengembalikan true bila cocok; false bila tidak cocok atau gagal baca.
  Future<bool> downloadChecksumAndVerify({
    required Uri checksumUrl,
    required File file,
  }) async {
    final String text;
    try {
      final response = await _dio.get<String>(
        checksumUrl.toString(),
        options: Options(
          responseType: ResponseType.plain,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      text = response.data ?? '';
    } catch (_) {
      return false;
    }
    final expected = parseChecksum(text);
    if (expected == null) {
      return false;
    }
    return verifyFile(file, expected);
  }

  /// Menutup koneksi HTTP milik downloader.
  void close() => _dio.close(force: true);

  /// Ambil token hash pertama dari teks checksum (`<hash>  <nama>` atau hash
  /// polos). Null bila tidak ada token heks yang valid.
  static String? parseChecksum(String text) {
    final token = text.trim().split(RegExp(r'\s+')).firstWhere(
      (part) => part.isNotEmpty,
      orElse: () => '',
    );
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(token)) {
      return null;
    }
    return token.toLowerCase();
  }

  /// Verifikasi [file] terhadap [expectedHex] memakai hash streaming.
  static Future<bool> verifyFile(File file, String expectedHex) async {
    try {
      if (!await file.exists()) {
        return false;
      }
      final digest = await sha256.bind(file.openRead()).first;
      return digest.toString() == expectedHex.toLowerCase();
    } catch (_) {
      return false;
    }
  }
}
