import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/welcome_media_item.dart';
import '../../kiosk/data/crm/http_transport.dart';
import 'carousel_api.dart';
import 'carousel_database.dart';
import 'carousel_downloader.dart';

class CarouselRepository {
  CarouselRepository({
    required this.config,
    required HttpTransport transport,
    CarouselDatabase? database,
    CarouselMediaDownloader? downloader,
    DateTime Function()? now,
  }) : _api = CarouselApi(config: config, transport: transport),
       _database = database ?? CarouselDatabase(),
       _downloader = downloader,
       _now = now ?? DateTime.now;

  final AppConfig config;
  final CarouselApi _api;
  final CarouselDatabase _database;
  final DateTime Function() _now;

  CarouselMediaDownloader? _downloader;
  bool _opened = false;

  Future<void> open() async {
    if (_opened) {
      return;
    }
    await _database.open();
    if (_downloader == null) {
      final support = await getApplicationSupportDirectory();
      _downloader = CarouselDownloader(
        config: config,
        mediaDirectory: Directory(p.join(support.path, 'carousel', 'media')),
      );
    }
    _opened = true;
  }

  Future<List<WelcomeMediaItem>> loadCached() async {
    await open();
    final records = await _database.loadOrdered();
    return records
        .map((record) => record.toMediaItem())
        .toList(growable: false);
  }

  Future<List<WelcomeMediaItem>> sync() async {
    await open();
    final remote = await _api.fetch();
    if (remote.isEmpty) {
      return loadCached();
    }

    final existing = await _database.loadById();
    final records = <CarouselRecord>[];
    final remoteIds = remote.map((item) => item.id).toSet();
    final syncedAt = _now().toUtc().toIso8601String();

    for (var position = 0; position < remote.length; position++) {
      final item = remote[position];
      final old = existing[item.id];
      final oldFileValid = old != null && File(old.localPath).existsSync();
      final needsDownload =
          old == null || old.updatedAt != item.updatedAt || !oldFileValid;

      String? localPath = oldFileValid ? old.localPath : null;
      var keptOld = old != null && oldFileValid;
      if (needsDownload) {
        final downloaded = await _downloader!.download(item);
        if (downloaded != null) {
          localPath = downloaded;
          keptOld = false;
        }
      }

      if (localPath == null) {
        continue;
      }

      records.add(
        CarouselRecord(
          id: item.id,
          position: position,
          mediaUrl: item.mediaUrl.toString(),
          kind: item.kind,
          title: item.title,
          subtitle: item.subtitle,
          updatedAt: keptOld ? old!.updatedAt : item.updatedAt,
          localPath: localPath,
          syncedAt: syncedAt,
        ),
      );
    }

    final removeIds = existing.keys
        .where((id) => !remoteIds.contains(id))
        .toSet();
    await _database.replaceAll(items: records, removeIds: removeIds);
    await _downloader!.cleanup(
      records.map((record) => record.localPath).toSet(),
    );
    await _database.writeSyncState('last_sync_at', syncedAt);
    return loadCached();
  }

  Future<void> close() async {
    final downloader = _downloader;
    _downloader = null;
    if (downloader is CarouselDownloader) {
      downloader.close();
    }
    await _database.close();
    _opened = false;
  }
}
