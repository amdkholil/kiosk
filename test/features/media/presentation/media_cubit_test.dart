import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/features/media/domain/kiosk_player.dart';
import 'package:rebuild_flutter/features/media/presentation/media_cubit.dart';
import 'package:rebuild_flutter/features/media/presentation/media_state.dart';

class FakePlayer implements KioskPlayer {
  final List<String> opened = <String>[];
  int playCalls = 0;
  int pauseCalls = 0;
  int disposeCalls = 0;
  bool failOpen = false;

  @override
  Object? get videoSurface => null;

  @override
  Future<void> open(String uri, {bool play = true}) async {
    if (failOpen) {
      failOpen = false;
      throw StateError('gagal membuka media');
    }
    opened.add(uri);
  }

  @override
  Future<void> play() async {
    playCalls++;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

List<WelcomeMediaItem> items() => const <WelcomeMediaItem>[
      WelcomeMediaItem(
        source: 'assets/video/a.mp4',
        title: 'A',
        duration: Duration(seconds: 3),
      ),
      WelcomeMediaItem(
        source: 'https://cdn.example.com/b.mp4',
        title: 'B',
        duration: Duration(seconds: 3),
      ),
      WelcomeMediaItem(
        source: '/srv/kiosk/c.mp4',
        title: 'C',
        duration: Duration(seconds: 3),
      ),
    ];

void main() {
  late FakePlayer player;

  blocTest<MediaCubit, MediaState>(
    'start membuka slide pertama dan memutar',
    build: () {
      player = FakePlayer();
      return MediaCubit(items: items(), player: player);
    },
    act: (cubit) => cubit.start(),
    verify: (cubit) {
      expect(cubit.state.index, 0);
      expect(cubit.state.playing, isTrue);
      expect(cubit.state.title, 'A');
      expect(player.opened, hasLength(1));
      expect(player.opened.single, 'asset:///assets/video/a.mp4');
    },
  );

  blocTest<MediaCubit, MediaState>(
    'next berputar ke slide berikutnya dan kembali ke awal',
    build: () {
      player = FakePlayer();
      return MediaCubit(items: items(), player: player);
    },
    act: (cubit) async {
      await cubit.start();
      await cubit.next();
      await cubit.next();
      await cubit.next();
    },
    verify: (cubit) {
      expect(cubit.state.index, 0);
      expect(player.opened, hasLength(4));
      expect(player.opened[1], 'https://cdn.example.com/b.mp4');
      expect(player.opened[2], 'file:///srv/kiosk/c.mp4');
    },
  );

  blocTest<MediaCubit, MediaState>(
    'media gagal dilewati setelah 5 detik',
    build: () {
      player = FakePlayer()..failOpen = true;
      return MediaCubit(items: items(), player: player);
    },
    act: (cubit) => cubit.start(),
    wait: const Duration(seconds: 5),
    verify: (cubit) {
      expect(cubit.state.index, 1);
      expect(cubit.state.failed, isFalse);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'pause dan play meneruskan ke player',
    build: () {
      player = FakePlayer();
      return MediaCubit(items: items(), player: player);
    },
    act: (cubit) async {
      await cubit.start();
      await cubit.pause();
      await cubit.play();
    },
    verify: (cubit) {
      expect(player.pauseCalls, 1);
      expect(player.playCalls, 1);
      expect(cubit.state.playing, isTrue);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'daftar kosong tidak membuka media',
    build: () {
      player = FakePlayer();
      return MediaCubit(items: const <WelcomeMediaItem>[], player: player);
    },
    act: (cubit) => cubit.start(),
    verify: (cubit) {
      expect(cubit.state.count, 0);
      expect(player.opened, isEmpty);
    },
  );

  test('default judul dan subjudul saat item tidak punya teks', () {
    final state = MediaState(
      items: const <WelcomeMediaItem>[
        WelcomeMediaItem(source: 'assets/video/a.mp4'),
      ],
    );
    expect(state.title, 'Welcome to AREA31');
    expect(state.subtitle, 'Scan your pass to get started');
  });
}
