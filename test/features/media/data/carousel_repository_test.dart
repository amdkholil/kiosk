import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/async/cancellation.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/features/kiosk/data/crm/http_transport.dart';
import 'package:rebuild_flutter/features/media/data/carousel_api.dart';
import 'package:rebuild_flutter/features/media/data/carousel_database.dart';
import 'package:rebuild_flutter/features/media/data/carousel_downloader.dart';
import 'package:rebuild_flutter/features/media/data/carousel_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

AppConfig _config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'username': 'device',
    'password': 'secret',
  });
}

String _payload({
  int id = 1,
  String type = 'image',
  String updatedAt = 'v1',
  String? title = 'A',
}) {
  return '{"count":1,"results":[{"id":$id,"title":"${title ?? ''}",'
      '"media_type":"$type","media_url":"/media/$id",'
      '"updated_at":"$updatedAt"}]}';
}

class FakeTransport implements HttpTransport {
  FakeTransport(this.body);

  String body;

  @override
  Future<HttpResponseData> get(
    Uri url, {
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) async => HttpResponseData(statusCode: 200, body: body);

  @override
  Future<HttpResponseData> put(
    Uri url, {
    required String body,
    required Duration timeout,
    Map<String, String>? headers,
    String? basicAuth,
    CancellationToken? cancelToken,
  }) {
    throw UnimplementedError();
  }
}

class FakeDownloader implements CarouselMediaDownloader {
  FakeDownloader(this.directory);

  final Directory directory;
  final List<int> downloaded = <int>[];
  Set<String> lastKeep = <String>{};
  bool fail = false;

  @override
  Future<String?> download(CarouselItemData item) async {
    downloaded.add(item.id);
    if (fail) {
      return null;
    }
    final file = File(
      p.join(directory.path, '${item.id}_${item.updatedAt}.bin'),
    );
    await file.writeAsString('media');
    return file.path;
  }

  @override
  Future<void> cleanup(Set<String> keepPaths) async {
    lastKeep = keepPaths;
  }
}

void main() {
  late Directory directory;
  late CarouselDatabase database;
  late FakeDownloader downloader;
  late FakeTransport transport;
  late CarouselRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('carousel_repo_');
    database = CarouselDatabase(
      factory: databaseFactoryFfi,
      directory: directory,
    );
    downloader = FakeDownloader(directory);
    transport = FakeTransport(_payload());
    repository = CarouselRepository(
      config: _config(),
      transport: transport,
      database: database,
      downloader: downloader,
      now: () => DateTime.utc(2026, 12, 8, 11),
    );
    await repository.open();
  });

  tearDown(() async {
    await repository.close();
    await directory.delete(recursive: true);
  });

  test('sync item baru mengunduh dan menyimpan cache', () async {
    final items = await repository.sync();

    expect(downloader.downloaded, <int>[1]);
    expect(items, hasLength(1));
    expect(items.single.kind, MediaKind.image);
    expect(items.single.source, contains('1_v1.bin'));
    expect(await repository.loadCached(), hasLength(1));
  });

  test('sync dengan updated_at sama tidak mengunduh ulang', () async {
    await repository.sync();
    await repository.sync();

    expect(downloader.downloaded, <int>[1]);
  });

  test('sync dengan updated_at baru mengunduh ulang', () async {
    await repository.sync();
    transport.body = _payload(updatedAt: 'v2');

    await repository.sync();

    expect(downloader.downloaded, <int>[1, 1]);
    expect(downloader.lastKeep.single, contains('1_v2.bin'));
  });

  test('file lokal hilang memicu unduhan ulang', () async {
    await repository.sync();
    final cached = await repository.loadCached();
    await File(cached.single.source).delete();

    await repository.sync();

    expect(downloader.downloaded, <int>[1, 1]);
  });

  test('unduhan gagal mempertahankan file lama yang valid', () async {
    await repository.sync();
    final before = await repository.loadCached();
    downloader.fail = true;
    transport.body = _payload(updatedAt: 'v2');

    final after = await repository.sync();

    expect(after.single.source, before.single.source);
    expect(await File(after.single.source).exists(), isTrue);
  });

  test('respons kosong mempertahankan cache', () async {
    await repository.sync();
    transport.body = '{"count":0,"results":[]}';

    final items = await repository.sync();

    expect(items, hasLength(1));
    expect(downloader.downloaded, <int>[1]);
  });
}
