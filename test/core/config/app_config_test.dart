import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';

Map<String, dynamic> baseJson({
  String crmBaseUrl = 'https://crm.example.com/',
  String? username = 'device',
  String? password = 'secret',
  int idleTimeoutMs = 7000,
  double passRatio = 0.6,
  Map<String, dynamic>? thresholds,
}) {
  return <String, dynamic>{
    'version': 1,
    'crm_base_url': crmBaseUrl,
    'username': username,
    'password': password,
    'idle_timeout_ms': idleTimeoutMs,
    'pass_ratio': passRatio,
    'face_thresholds':
        thresholds ??
        <String, dynamic>{
          'min_face_size_ratio': 0.08,
          'min_detection_confidence': 0.5,
          'min_eye_contrast': 0.15,
          'min_lower_face_visibility': 0.35,
          'uncertain_band': 0.6,
        },
  };
}

AppConfig parse(Map<String, dynamic> json) =>
    AppConfig.loadFromString(jsonEncode(json));

void main() {
  group('AppConfig', () {
    test('memuat konfigurasi valid dan menormalkan base URL', () {
      final config = parse(baseJson(crmBaseUrl: 'https://crm.example.com'));

      expect(config.crmBaseUrl.toString(), 'https://crm.example.com/');
      expect(config.username, 'device');
      expect(config.password, 'secret');
      expect(config.idleTimeout, const Duration(milliseconds: 7000));
      expect(config.passRatio, 0.6);
      expect(config.maxGetRetries, 2);
      expect(config.thresholds.minEyeContrast, 0.15);
    });

    test('menerapkan default saat field opsional tidak ada', () {
      final config = parse(baseJson());

      expect(config.scannerBaudRate, 9600);
      expect(config.cameraWidth, 640);
      expect(config.cameraHeight, 480);
      expect(config.fullscreen, isTrue);
      expect(config.titleBarVisible, isFalse);
      expect(config.minValidationFrames, 5);
      expect(config.shadowMode, isFalse);
      expect(config.notificationsEnabled, isTrue);
      expect(config.ntfyTopic, 'kiosK2');
      expect(config.maxGetRetries, 2);
      expect(config.manualEntryEnabled, isTrue);
      expect(config.manualEntryVisible, isFalse);
    });

    test('membaca title_bar_visible', () {
      final visible = parse(baseJson()..['title_bar_visible'] = '1');
      final hidden = parse(baseJson()..['title_bar_visible'] = '0');

      expect(visible.titleBarVisible, isTrue);
      expect(hidden.titleBarVisible, isFalse);
    });

    test('theme_mode default gelap dan menolak nilai asing', () {
      expect(parse(baseJson()).themeMode, 'dark');
      expect(parse(baseJson()..['theme_mode'] = 'light').themeMode, 'light');
      expect(parse(baseJson()..['theme_mode'] = ' Light ').themeMode, 'light');
      expect(
        () => parse(baseJson()..['theme_mode'] = 'auto'),
        throwsA(isA<ConfigException>()),
      );
    });

    test('membaca manual_entry_visible', () {
      final visible = parse(baseJson()..['manual_entry_visible'] = true);
      final hidden = parse(baseJson()..['manual_entry_visible'] = false);

      expect(visible.manualEntryVisible, isTrue);
      expect(hidden.manualEntryVisible, isFalse);
    });

    test('face_landmark_labels default mati dan bisa diaktifkan', () {
      expect(parse(baseJson()).faceLandmarkLabels, isFalse);
      expect(
        parse(baseJson()..['face_landmark_labels'] = true).faceLandmarkLabels,
        isTrue,
      );
    });

    test('face_overlay_enabled default mati dan bisa diaktifkan', () {
      expect(parse(baseJson()).faceOverlayEnabled, isFalse);
      expect(
        parse(baseJson()..['face_overlay_enabled'] = true).faceOverlayEnabled,
        isTrue,
      );
    });

    test('tls_skip_verify default false dan bisa diaktifkan', () {
      expect(parse(baseJson()).tlsSkipVerify, isFalse);
      expect(
        parse(baseJson()..['tls_skip_verify'] = true).tlsSkipVerify,
        isTrue,
      );
    });

    test('camera_mirror default false dan bisa diaktifkan', () {
      expect(parse(baseJson()).cameraMirror, isFalse);
      expect(
        parse(baseJson()..['camera_mirror'] = true).cameraMirror,
        isTrue,
      );
      expect(
        parse(baseJson()..['camera_mirror'] = '1').cameraMirror,
        isTrue,
      );
    });

    test('menolak URL CRM yang tidak valid', () {
      expect(
        () => parse(baseJson(crmBaseUrl: 'bukan-url')),
        throwsA(isA<ConfigException>()),
      );
      expect(
        () => parse(baseJson(crmBaseUrl: 'ftp://crm.example.com/')),
        throwsA(isA<ConfigException>()),
      );
    });

    test('menolak username tanpa password', () {
      expect(
        () => parse(baseJson(username: 'device', password: null)),
        throwsA(isA<ConfigException>()),
      );
    });

    test('menolak ambang di luar rentang 0..1', () {
      expect(
        () => parse(
          baseJson(thresholds: <String, dynamic>{'min_eye_contrast': 2.0}),
        ),
        throwsA(isA<ConfigException>()),
      );
    });

    test('menolak pass ratio di luar rentang 0..1', () {
      expect(
        () => parse(baseJson(passRatio: 1.5)),
        throwsA(isA<ConfigException>()),
      );
    });

    test('menolak JSON yang tidak valid', () {
      expect(
        () => AppConfig.loadFromString('{invalid'),
        throwsA(isA<ConfigException>()),
      );
    });

    test('memuat file contoh konfigurasi', () {
      final config = AppConfig.loadFromFile('config/kiosk_config.example.json');

      expect(config.version, 1);
      expect(config.crmBaseUrl.host, '127.0.0.1');
      expect(config.faceDetectorModelPath, isNotEmpty);
    });

    test('dua nilai konfigurasi berbeda dibaca sesuai isinya', () {
      final first = parse(baseJson(idleTimeoutMs: 1000));
      final second = parse(baseJson(idleTimeoutMs: 9000));

      expect(first.idleTimeout, const Duration(milliseconds: 1000));
      expect(second.idleTimeout, const Duration(milliseconds: 9000));
      expect(first.idleTimeout, isNot(second.idleTimeout));
    });

    test('menerima boolean gaya kiosk.ini (1/0)', () {
      final json = baseJson()
        ..['fullscreen'] = 1
        ..['shadow_mode'] = 0;
      final config = parse(json);

      expect(config.fullscreen, isTrue);
      expect(config.titleBarVisible, isFalse);
      expect(config.shadowMode, isFalse);
    });
  });
}
