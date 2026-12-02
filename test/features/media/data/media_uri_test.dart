import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/media/data/media_uri.dart';

void main() {
  group('MediaUris.resolve', () {
    test('aset menjadi asset URI', () {
      expect(
        MediaUris.resolve('assets/video/intro.mp4'),
        'asset:///assets/video/intro.mp4',
      );
    });

    test('URL HTTP dan HTTPS dibiarkan', () {
      expect(
        MediaUris.resolve('https://cdn.example.com/a.mp4'),
        'https://cdn.example.com/a.mp4',
      );
      expect(
        MediaUris.resolve('http://cdn.example.com/a.mp4'),
        'http://cdn.example.com/a.mp4',
      );
    });

    test('file URI dibiarkan', () {
      expect(
        MediaUris.resolve('file:///D:/kiosk/a.mp4'),
        'file:///D:/kiosk/a.mp4',
      );
    });

    test('path absolut Windows menjadi file URI dengan slash', () {
      expect(
        MediaUris.resolve(r'D:\kiosk\media\a.mp4'),
        'file:///D:/kiosk/media/a.mp4',
      );
      expect(
        MediaUris.resolve('D:/kiosk/media/a.mp4'),
        'file:///D:/kiosk/media/a.mp4',
      );
    });

    test('path absolut POSIX menjadi file URI', () {
      expect(
        MediaUris.resolve('/srv/kiosk/a.mp4'),
        'file:///srv/kiosk/a.mp4',
      );
    });

    test('path relatif non-aset ditolak', () {
      expect(
        () => MediaUris.resolve('media/a.mp4'),
        throwsArgumentError,
      );
    });
  });

  group('MediaUris.poster', () {
    test('poster aset memakai AssetImage', () {
      expect(
        MediaUris.poster('assets/images/intro_poster.jpg'),
        isA<AssetImage>(),
      );
    });

    test('poster HTTP memakai NetworkImage', () {
      expect(
        MediaUris.poster('https://cdn.example.com/a.jpg'),
        isA<NetworkImage>(),
      );
    });

    test('poster file memakai FileImage', () {
      expect(
        MediaUris.poster('file:///D:/kiosk/a.jpg'),
        isA<FileImage>(),
      );
    });

    test('poster tidak dikenal menghasilkan null', () {
      expect(MediaUris.poster('relative/a.jpg'), isNull);
      expect(MediaUris.poster(null), isNull);
    });
  });
}
