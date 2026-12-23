import 'dart:convert';
import 'dart:io';

import 'app_config.dart';

abstract interface class ConfigStore {
  Map<String, dynamic> loadMap();

  AppConfig load();

  Future<void> save(Map<String, dynamic> patch);

  String get writePath;
}

class JsonConfigStore implements ConfigStore {
  JsonConfigStore({required this.readPath, required this.writePath});

  final String readPath;
  @override
  final String writePath;

  @override
  Map<String, dynamic> loadMap() {
    final file = File(readPath);
    if (!file.existsSync()) {
      throw ConfigException('File konfigurasi tidak ditemukan: $readPath');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(file.readAsStringSync());
    } on FormatException catch (error) {
      throw ConfigException('JSON tidak valid: ${error.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw ConfigException('Konfigurasi harus berupa objek JSON');
    }
    return decoded;
  }

  @override
  AppConfig load() => AppConfig.fromJson(loadMap());

  Future<void> _saveTail = Future<void>.value();

  @override
  Future<void> save(Map<String, dynamic> patch) {
    final next = _saveTail.then((_) => _saveNow(patch));
    _saveTail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> _saveNow(Map<String, dynamic> patch) async {
    final base = loadMap();
    final merged = <String, dynamic>{...base, ...patch};
    final thresholds = <String, dynamic>{
      ..._asMap(base['face_thresholds']),
      ..._asMap(patch['face_thresholds']),
    };
    if (patch.containsKey('face_thresholds')) {
      merged['face_thresholds'] = thresholds;
    }

    // Validasi penuh sebelum menulis apa pun.
    AppConfig.fromJson(merged);

    final target = File(writePath);
    final backup = File('$writePath.bak');
    await target.parent.create(recursive: true);
    if (await target.exists()) {
      await target.copy(backup.path);
    }

    final temp = File('$writePath.${DateTime.now().microsecondsSinceEpoch}.tmp');
    try {
      await temp.writeAsString(
        const JsonEncoder.withIndent('  ').convert(merged),
      );
      try {
        await temp.rename(writePath);
      } catch (_) {
        // Windows menolak rename menimpa file yang sudah ada; hapus lalu
        // rename, dan pulihkan backup bila rename kedua tetap gagal.
        if (await target.exists()) {
          await target.delete();
        }
        try {
          await temp.rename(writePath);
        } catch (_) {
          if (!await target.exists() && await backup.exists()) {
            await backup.copy(writePath);
          }
          rethrow;
        }
      }
    } catch (error) {
      if (await temp.exists()) {
        await temp.delete();
      }
      throw ConfigException('Gagal menyimpan konfigurasi: $error');
    }
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }
}
