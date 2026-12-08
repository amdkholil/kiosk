import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';

Map<String, dynamic> _base({Map<String, dynamic>? extra}) {
  return <String, dynamic>{
    'version': 1,
    'crm_base_url': 'https://crm.example.com/',
    'username': 'device',
    'password': 'secret',
    ...?extra,
  };
}

AppConfig _parse(Map<String, dynamic> json) =>
    AppConfig.loadFromString(jsonEncode(json));

void main() {
  test('tanpa welcome_media memakai welcome_video_path', () {
    final config = _parse(_base());
    expect(config.welcomeMedia, hasLength(1));
    expect(config.welcomeMedia.single.source, 'assets/video/intro.mp4');
    expect(
      config.welcomeMedia.single.duration,
      const Duration(milliseconds: 12000),
    );
  });

  test('welcome_media array dipetakan berurutan', () {
    final config = _parse(
      _base(
        extra: <String, dynamic>{
          'welcome_media': <Map<String, dynamic>>[
            <String, dynamic>{
              'source': 'assets/video/a.mp4',
              'poster': 'assets/images/a.jpg',
              'title': 'A',
              'subtitle': 'Slide A',
              'duration_ms': 8000,
            },
            <String, dynamic>{'source': 'https://cdn.example.com/b.mp4'},
            <String, dynamic>{
              'source': 'file:///D:/kiosk/c.mp4',
              'duration_ms': 5000,
            },
          ],
        },
      ),
    );

    expect(config.welcomeMedia, hasLength(3));
    expect(config.welcomeMedia[0].title, 'A');
    expect(config.welcomeMedia[0].duration, const Duration(seconds: 8));
    expect(config.welcomeMedia[1].source, 'https://cdn.example.com/b.mp4');
    expect(config.welcomeMedia[1].duration, const Duration(seconds: 12));
    expect(config.welcomeMedia[2].source, 'file:///D:/kiosk/c.mp4');
  });

  test('media_type image dan video dipetakan', () {
    final config = _parse(
      _base(
        extra: <String, dynamic>{
          'welcome_media': <Map<String, dynamic>>[
            <String, dynamic>{
              'source': 'assets/images/a.png',
              'media_type': 'image',
            },
            <String, dynamic>{
              'source': 'assets/video/b.mp4',
              'media_type': 'video',
            },
          ],
        },
      ),
    );

    expect(config.welcomeMedia[0].kind, MediaKind.image);
    expect(config.welcomeMedia[1].kind, MediaKind.video);
  });

  test('media_type tidak dikenal ditolak', () {
    expect(
      () => _parse(
        _base(
          extra: <String, dynamic>{
            'welcome_media': <Map<String, dynamic>>[
              <String, dynamic>{
                'source': 'assets/images/a.png',
                'media_type': 'gif',
              },
            ],
          },
        ),
      ),
      throwsA(isA<ConfigException>()),
    );
  });

  test('array kosong memakai fallback welcome_video_path', () {
    final config = _parse(
      _base(
        extra: <String, dynamic>{
          'welcome_video_path': 'assets/video/legacy.mp4',
          'welcome_media': <Map<String, dynamic>>[],
        },
      ),
    );
    expect(config.welcomeMedia.single.source, 'assets/video/legacy.mp4');
  });

  test('array terisi mengabaikan welcome_video_path', () {
    final config = _parse(
      _base(
        extra: <String, dynamic>{
          'welcome_video_path': 'assets/video/legacy.mp4',
          'welcome_media': <Map<String, dynamic>>[
            <String, dynamic>{'source': 'assets/video/new.mp4'},
          ],
        },
      ),
    );
    expect(config.welcomeMedia.single.source, 'assets/video/new.mp4');
  });

  test('skema sumber tidak didukung ditolak dengan indeks', () {
    expect(
      () => _parse(
        _base(
          extra: <String, dynamic>{
            'welcome_media': <Map<String, dynamic>>[
              <String, dynamic>{'source': 'assets/video/a.mp4'},
              <String, dynamic>{'source': 'ftp://server/v.mp4'},
            ],
          },
        ),
      ),
      throwsA(
        isA<ConfigException>().having(
          (error) => error.message,
          'message',
          contains('welcome_media[1].source'),
        ),
      ),
    );
  });

  test('durasi kurang dari 3000 ditolak', () {
    expect(
      () => _parse(
        _base(
          extra: <String, dynamic>{
            'welcome_media': <Map<String, dynamic>>[
              <String, dynamic>{
                'source': 'assets/video/a.mp4',
                'duration_ms': 1000,
              },
            ],
          },
        ),
      ),
      throwsA(
        isA<ConfigException>().having(
          (error) => error.message,
          'message',
          contains('duration_ms'),
        ),
      ),
    );
  });

  test('welcome_media bukan array ditolak', () {
    expect(
      () => _parse(
        _base(
          extra: <String, dynamic>{
            'welcome_media': <String, dynamic>{'source': 'a.mp4'},
          },
        ),
      ),
      throwsA(
        isA<ConfigException>().having(
          (error) => error.message,
          'message',
          contains('welcome_media'),
        ),
      ),
    );
  });

  test('slide tanpa source ditolak', () {
    expect(
      () => _parse(
        _base(
          extra: <String, dynamic>{
            'welcome_media': <Map<String, dynamic>>[
              <String, dynamic>{'poster': 'assets/images/a.jpg'},
            ],
          },
        ),
      ),
      throwsA(
        isA<ConfigException>().having(
          (error) => error.message,
          'message',
          contains('welcome_media[0].source'),
        ),
      ),
    );
  });
  test('ketiga file config memuat welcome_media valid', () {
    for (final path in <String>[
      'config/kiosk_config.json',
      'config/kiosk_config.linux.json',
      'config/kiosk_config.example.json',
    ]) {
      final config = AppConfig.loadFromFile(path);
      expect(config.welcomeMedia, isNotEmpty, reason: path);
      expect(config.welcomeMedia.first.source, isNotEmpty, reason: path);
    }
  });
}
