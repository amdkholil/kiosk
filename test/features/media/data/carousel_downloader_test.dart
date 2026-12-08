import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/features/media/data/carousel_api.dart';
import 'package:rebuild_flutter/features/media/data/carousel_downloader.dart';

AppConfig _config() {
  return AppConfig.fromJson(<String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'request_timeout_ms': 2000,
  });
}

CarouselItemData _item(Uri url) => CarouselItemData(
  id: 7,
  mediaUrl: url,
  kind: MediaKind.image,
  updatedAt: '2026-12-08T11:00:00',
);

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('carousel_download_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('mengunduh ke file final dan cleanup file yatim', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((request) async {
      request.response
        ..statusCode = 200
        ..add(<int>[1, 2, 3, 4]);
      await request.response.close();
    });
    final downloader = CarouselDownloader(
      config: _config(),
      mediaDirectory: directory,
    );
    final url = Uri.parse(
      'http://${server.address.host}:${server.port}/media/a.png',
    );

    final path = await downloader.download(_item(url));
    expect(path, isNotNull);
    expect(await File(path!).readAsBytes(), <int>[1, 2, 3, 4]);

    final orphan = File(p.join(directory.path, 'orphan.bin'));
    await orphan.writeAsString('old');
    await downloader.cleanup(<String>{path});
    expect(await orphan.exists(), isFalse);
  });

  test('respons HTTP gagal tidak menghasilkan file final', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((request) async {
      request.response.statusCode = 500;
      await request.response.close();
    });
    final downloader = CarouselDownloader(
      config: _config(),
      mediaDirectory: directory,
    );
    final url = Uri.parse(
      'http://${server.address.host}:${server.port}/media/a.png',
    );

    final path = await downloader.download(_item(url));

    expect(path, isNull);
    expect(
      directory.listSync().whereType<File>().where(
        (file) => file.path.endsWith('.png'),
      ),
      isEmpty,
    );
  });
}
