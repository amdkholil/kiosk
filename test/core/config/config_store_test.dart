import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/config_store.dart';

void main() {
  late Directory directory;
  late String path;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('config_store_');
    path = p.join(directory.path, 'kiosk_config.json');
    await File(path).writeAsString(
      jsonEncode(<String, dynamic>{
        'version': 1,
        'crm_base_url': 'https://old.example.com/',
        'username': 'old',
        'password': 'secret',
        'custom_future_field': 'keep-me',
        'face_thresholds': <String, dynamic>{'min_detection_confidence': 0.5},
      }),
    );
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('loadMap dan load membaca config', () {
    final store = JsonConfigStore(readPath: path, writePath: path);

    expect(store.loadMap()['custom_future_field'], 'keep-me');
    expect(store.load().crmBaseUrl.toString(), 'https://old.example.com/');
  });

  test('save patch mempertahankan field lama dan membuat backup', () async {
    final store = JsonConfigStore(readPath: path, writePath: path);

    await store.save(<String, dynamic>{
      'crm_base_url': 'https://new.example.com/',
    });

    final saved = jsonDecode(File(path).readAsStringSync()) as Map;
    expect(saved['crm_base_url'], 'https://new.example.com/');
    expect(saved['custom_future_field'], 'keep-me');
    expect(File('$path.bak').existsSync(), isTrue);
  });

  test('save invalid tidak mengubah config', () async {
    final store = JsonConfigStore(readPath: path, writePath: path);
    final before = File(path).readAsStringSync();

    await expectLater(
      store.save(<String, dynamic>{'crm_base_url': 'not a url'}),
      throwsA(isA<ConfigException>()),
    );

    expect(File(path).readAsStringSync(), before);
  });

  test('face_thresholds patch digabung, tidak menghapus field lain', () async {
    final store = JsonConfigStore(readPath: path, writePath: path);

    await store.save(<String, dynamic>{
      'face_thresholds': <String, dynamic>{'uncertain_band': 0.7},
    });

    final saved = jsonDecode(File(path).readAsStringSync()) as Map;
    final thresholds = saved['face_thresholds'] as Map;
    expect(thresholds['uncertain_band'], 0.7);
    expect(thresholds['min_detection_confidence'], 0.5);
  });
}
