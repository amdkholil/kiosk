import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../../core/config/app_config.dart';
import '../../../core/config/welcome_media_item.dart';
import '../../../core/network/kiosk_http_client.dart';
import 'carousel_api.dart';

abstract interface class CarouselMediaDownloader {
  Future<String?> download(CarouselItemData item);

  Future<void> cleanup(Set<String> keepPaths);
}

class CarouselDownloader implements CarouselMediaDownloader {
  CarouselDownloader({
    required this.config,
    required this.mediaDirectory,
    Dio? dio,
  }) : _dio =
           dio ??
           createKioskDio(
             connectTimeout: config.requestTimeout,
             skipTlsVerify: config.tlsSkipVerify,
           );

  final AppConfig config;
  final Directory mediaDirectory;
  final Dio _dio;

  /// Menutup koneksi HTTP pemilik downloader.
  void close() => _dio.close(force: true);

  String? get _basicAuth {
    final username = config.username;
    final password = config.password;
    if (username == null || password == null) {
      return null;
    }
    return 'Basic ${base64Encode(utf8.encode('$username:$password'))}';
  }

  @override
  Future<String?> download(CarouselItemData item) async {
    await mediaDirectory.create(recursive: true);
    final extension = _extension(item);
    final version = item.updatedAt.replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
    final finalPath = p.join(
      mediaDirectory.path,
      '${item.id}_${version.isEmpty ? 'v' : version}$extension',
    );
    final tempPath = '$finalPath.part';
    final temp = File(tempPath);
    if (await temp.exists()) {
      await temp.delete();
    }

    try {
      await _dio.download(
        item.mediaUrl.toString(),
        tempPath,
        options: Options(
          followRedirects: true,
          headers: _basicAuth == null
              ? null
              : <String, String>{'Authorization': _basicAuth!},
          receiveTimeout: const Duration(minutes: 5),
        ),
        deleteOnError: true,
      );
      if (!await temp.exists() || await temp.length() == 0) {
        return null;
      }
      final target = File(finalPath);
      if (await target.exists()) {
        await target.delete();
      }
      await temp.rename(finalPath);
      return finalPath;
    } catch (_) {
      if (await temp.exists()) {
        await temp.delete();
      }
      return null;
    }
  }

  @override
  Future<void> cleanup(Set<String> keepPaths) async {
    if (!await mediaDirectory.exists()) {
      return;
    }
    final keep = keepPaths.map((path) => p.normalize(path)).toSet();
    await for (final entity in mediaDirectory.list(followLinks: false)) {
      if (entity is! File) {
        continue;
      }
      final path = p.normalize(entity.path);
      if (keep.contains(path)) {
        continue;
      }
      try {
        await entity.delete();
      } catch (_) {
        // File mungkin sedang dipakai player; cleanup berikutnya akan mencoba.
      }
    }
  }

  String _extension(CarouselItemData item) {
    final extension = p.extension(item.mediaUrl.path);
    if (extension.isNotEmpty && extension.length <= 8) {
      return extension;
    }
    return item.kind == MediaKind.image ? '.jpg' : '.mp4';
  }
}
