import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/config/welcome_media_item.dart';

class CarouselRecord {
  const CarouselRecord({
    required this.id,
    required this.position,
    required this.mediaUrl,
    required this.kind,
    required this.updatedAt,
    required this.localPath,
    required this.syncedAt,
    this.title,
    this.subtitle,
  });

  final int id;
  final int position;
  final String mediaUrl;
  final MediaKind kind;
  final String updatedAt;
  final String localPath;
  final String syncedAt;
  final String? title;
  final String? subtitle;

  WelcomeMediaItem toMediaItem() {
    return WelcomeMediaItem(
      source: localPath,
      title: title,
      subtitle: subtitle,
      kind: kind,
      duration: const Duration(milliseconds: 12000),
    );
  }
}

class CarouselDatabase {
  CarouselDatabase({DatabaseFactory? factory, Directory? directory})
    : _factory = factory,
      _directory = directory;

  final DatabaseFactory? _factory;
  final Directory? _directory;
  Database? _database;

  Future<void> open() async {
    if (_database != null) {
      return;
    }
    final factory = _factory ?? _ffiFactory();
    final directory = _directory ?? await _supportDirectory();
    final carouselDir = Directory(p.join(directory.path, 'carousel'));
    await carouselDir.create(recursive: true);
    _database = await factory.openDatabase(
      p.join(carouselDir.path, 'carousel.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE carousel_items (
              id INTEGER PRIMARY KEY,
              position INTEGER NOT NULL,
              media_url TEXT NOT NULL,
              media_type TEXT NOT NULL,
              title TEXT,
              subtitle TEXT,
              updated_at TEXT NOT NULL,
              local_path TEXT NOT NULL,
              synced_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE sync_state (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      ),
    );
  }

  DatabaseFactory _ffiFactory() {
    sqfliteFfiInit();
    return databaseFactoryFfi;
  }

  Future<Directory> _supportDirectory() => getApplicationSupportDirectory();

  Future<List<CarouselRecord>> loadOrdered() async {
    final db = _requireDatabase();
    final rows = await db.query(
      'carousel_items',
      orderBy: 'position ASC, id ASC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<Map<int, CarouselRecord>> loadById() async {
    final items = await loadOrdered();
    return <int, CarouselRecord>{for (final item in items) item.id: item};
  }

  Future<void> replaceAll({
    required List<CarouselRecord> items,
    required Set<int> removeIds,
  }) async {
    final db = _requireDatabase();
    await db.transaction((txn) async {
      if (removeIds.isNotEmpty) {
        final placeholders = List.filled(removeIds.length, '?').join(',');
        await txn.delete(
          'carousel_items',
          where: 'id IN ($placeholders)',
          whereArgs: removeIds.toList(growable: false),
        );
      }
      for (final item in items) {
        await txn.insert(
          'carousel_items',
          _toRow(item),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<String?> readSyncState(String key) async {
    final db = _requireDatabase();
    final rows = await db.query(
      'sync_state',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  Future<void> writeSyncState(String key, String value) async {
    final db = _requireDatabase();
    await db.insert('sync_state', <String, Object?>{
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Database _requireDatabase() {
    final db = _database;
    if (db == null) {
      throw StateError('CarouselDatabase belum dibuka');
    }
    return db;
  }

  Map<String, Object?> _toRow(CarouselRecord item) {
    return <String, Object?>{
      'id': item.id,
      'position': item.position,
      'media_url': item.mediaUrl,
      'media_type': item.kind.name,
      'title': item.title,
      'subtitle': item.subtitle,
      'updated_at': item.updatedAt,
      'local_path': item.localPath,
      'synced_at': item.syncedAt,
    };
  }

  CarouselRecord _fromRow(Map<String, Object?> row) {
    final type = row['media_type'];
    return CarouselRecord(
      id: row['id'] as int,
      position: row['position'] as int,
      mediaUrl: row['media_url'] as String,
      kind: type == 'image' ? MediaKind.image : MediaKind.video,
      title: row['title'] as String?,
      subtitle: row['subtitle'] as String?,
      updatedAt: row['updated_at'] as String,
      localPath: row['local_path'] as String,
      syncedAt: row['synced_at'] as String,
    );
  }
}
