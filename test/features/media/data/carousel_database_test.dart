import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/features/media/data/carousel_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory directory;
  late CarouselDatabase database;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('carousel_db_');
    database = CarouselDatabase(
      factory: databaseFactoryFfi,
      directory: directory,
    );
    await database.open();
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  test('round-trip item dan urutan position', () async {
    await database.replaceAll(
      items: const <CarouselRecord>[
        CarouselRecord(
          id: 2,
          position: 1,
          mediaUrl: 'https://crm/b.mp4',
          kind: MediaKind.video,
          updatedAt: 'v2',
          localPath: '/tmp/b.mp4',
          syncedAt: 'now',
        ),
        CarouselRecord(
          id: 1,
          position: 0,
          mediaUrl: 'https://crm/a.png',
          kind: MediaKind.image,
          title: 'A',
          updatedAt: 'v1',
          localPath: '/tmp/a.png',
          syncedAt: 'now',
        ),
      ],
      removeIds: const <int>{},
    );

    final items = await database.loadOrdered();

    expect(items.map((item) => item.id), <int>[1, 2]);
    expect(items.first.kind, MediaKind.image);
    expect(items.first.title, 'A');
  });

  test('replaceAll menghapus id yang tidak ada', () async {
    await database.replaceAll(
      items: const <CarouselRecord>[
        CarouselRecord(
          id: 1,
          position: 0,
          mediaUrl: 'https://crm/a.png',
          kind: MediaKind.image,
          updatedAt: 'v1',
          localPath: '/tmp/a.png',
          syncedAt: 'now',
        ),
      ],
      removeIds: const <int>{},
    );

    await database.replaceAll(
      items: const <CarouselRecord>[],
      removeIds: const <int>{1},
    );

    expect(await database.loadOrdered(), isEmpty);
  });

  test('sync state dapat disimpan dan dibaca', () async {
    expect(await database.readSyncState('last_sync_at'), isNull);
    await database.writeSyncState('last_sync_at', '2026-12-08T11:00:00Z');
    expect(
      await database.readSyncState('last_sync_at'),
      '2026-12-08T11:00:00Z',
    );
  });
}
