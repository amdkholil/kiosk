import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/logging/kiosk_file_logger.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('kiosk_file_logger_test');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('menulis file harian dan menambahkan baris tanpa menimpa', () {
    final logger = KioskFileLogger(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 22, 11, 13, 14, 253),
    );

    logger.info('baris pertama');
    logger.error('baris kedua', data: <String, Object?>{'code': 500});

    final file = File(p.join(tempDir.path, 'kiosk-2026-12-22.log'));
    expect(file.existsSync(), isTrue);
    final lines = file.readAsLinesSync();
    expect(lines, hasLength(2));
    expect(lines[0], contains('2026-12-22 11:13:14.253'));
    expect(lines[0], contains('[INFO] baris pertama'));
    expect(lines[1], contains('[ERROR] baris kedua'));
    expect(lines[1], contains('"code":500'));
  });

  test('meredaksi nilai sensitif pada data dan body JSON', () {
    final logger = KioskFileLogger(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 22, 11),
    );

    logger.warn(
      'checkin',
      data: <String, Object?>{
        'password': 'supersecret',
        'username': 'device-user',
        'authorization': 'Basic abcdef',
        'token': 'token123',
        'photo_data': 'base64foto',
        'name': 'Budi',
      },
    );
    logger.info(
      'body {"password":"jsonsecret","token":"jsontoken","status":"in"}',
    );

    final text = File(
      p.join(tempDir.path, 'kiosk-2026-12-22.log'),
    ).readAsStringSync();
    for (final secret in <String>[
      'supersecret',
      'device-user',
      'Basic abcdef',
      'token123',
      'base64foto',
      'jsonsecret',
      'jsontoken',
    ]) {
      expect(text, isNot(contains(secret)), reason: 'bocor: $secret');
    }
    expect(text, contains('[REDACTED]'));
    expect(text, contains('Budi'));
    expect(text, contains('"status":"in"'));
  });

  test('memotong baris yang melebihi batas panjang', () {
    final logger = KioskFileLogger(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 22, 11),
      maxMessageLength: 120,
    );

    logger.info('x' * 500);

    final line = File(
      p.join(tempDir.path, 'kiosk-2026-12-22.log'),
    ).readAsLinesSync().single;
    expect(line, contains('[TRUNCATED]'));
    expect(line.length, lessThan(250));
    expect(line, isNot(contains('x' * 200)));
  });

  test('retensi menghapus file >7 hari dan menyisakan <=7 hari', () {
    File(p.join(tempDir.path, 'kiosk-2026-12-15.log'))
        .writeAsStringSync('keep-7-days');
    File(p.join(tempDir.path, 'kiosk-2026-12-14.log'))
        .writeAsStringSync('hapus');
    File(p.join(tempDir.path, 'catatan.txt')).writeAsStringSync('keep');

    final logger = KioskFileLogger(directory: tempDir);
    logger.cleanupExpired(now: DateTime(2026, 12, 22, 10));

    expect(
      File(p.join(tempDir.path, 'kiosk-2026-12-15.log')).existsSync(),
      isTrue,
    );
    expect(
      File(p.join(tempDir.path, 'kiosk-2026-12-14.log')).existsSync(),
      isFalse,
    );
    expect(File(p.join(tempDir.path, 'catatan.txt')).existsSync(), isTrue);
  });

  test('pergantian tanggal membuka file baru dan membersihkan log lama', () {
    var now = DateTime(2026, 12, 22, 23, 59);
    final logger = KioskFileLogger(directory: tempDir, clock: () => now);

    logger.info('hari pertama');
    File(p.join(tempDir.path, 'kiosk-2026-12-14.log'))
        .writeAsStringSync('expired');

    now = DateTime(2026, 12, 23, 0, 1);
    logger.info('hari kedua');

    expect(
      File(p.join(tempDir.path, 'kiosk-2026-12-22.log')).existsSync(),
      isTrue,
    );
    expect(
      File(p.join(tempDir.path, 'kiosk-2026-12-23.log')).existsSync(),
      isTrue,
    );
    expect(
      File(p.join(tempDir.path, 'kiosk-2026-12-14.log')).existsSync(),
      isFalse,
    );
  });

  test('fail-safe saat direktori log tidak dapat dibuat', () {
    final blocked = File(p.join(tempDir.path, 'blocked'))
      ..writeAsStringSync('bukan direktori');
    final logger = KioskFileLogger(
      directory: Directory(blocked.path),
      clock: () => DateTime(2026, 12, 22, 11),
    );

    expect(() => logger.error('tetap aman'), returnsNormally);
    expect(() => logger.cleanupExpired(), returnsNormally);
  });

  test('lokasi log default Windows dan Linux', () {
    final windows = KioskFileLogger.defaultDirectory(
      isWindows: true,
      environment: <String, String>{
        'LOCALAPPDATA': r'C:\Users\kiosk\AppData\Local',
      },
    );
    expect(
      windows.path,
      p.join(r'C:\Users\kiosk\AppData\Local', 'AREA31 Kiosk', 'logs'),
    );

    final linux = KioskFileLogger.defaultDirectory(
      isWindows: false,
      environment: <String, String>{'HOME': '/home/kiosk'},
    );
    expect(
      linux.path,
      p.join('/home/kiosk', '.local', 'share', 'AREA31 Kiosk', 'logs'),
    );
  });

  test('berhenti menulis saat batas ukuran file harian tercapai', () {
    final logger = KioskFileLogger(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 22, 11),
      maxFileBytes: 16,
    );

    logger.info('baris pertama yang panjang');
    logger.info('baris kedua harusnya dilewati');

    final lines = File(
      p.join(tempDir.path, 'kiosk-2026-12-22.log'),
    ).readAsLinesSync();
    expect(lines, hasLength(1));
    expect(lines.single, contains('baris pertama'));
  });

  test('logger disabled tidak menulis file', () {
    final logger = KioskFileLogger.disabled(directory: tempDir);
    logger.error('tidak boleh menulis');
    expect(tempDir.listSync(), isEmpty);
  });
}
