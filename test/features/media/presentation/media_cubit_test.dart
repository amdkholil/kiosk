import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/config/app_config.dart';
import 'package:rebuild_flutter/core/config/welcome_media_item.dart';
import 'package:rebuild_flutter/features/media/data/carousel_repository.dart';
import 'package:rebuild_flutter/features/media/domain/kiosk_player.dart';
import 'package:rebuild_flutter/features/media/presentation/media_cubit.dart';
import 'package:rebuild_flutter/features/media/presentation/media_state.dart';

class FakePlayer implements KioskPlayer {
  final List<String> opened = <String>[];
  int playCalls = 0;
  int pauseCalls = 0;
  int disposeCalls = 0;
  int stopCalls = 0;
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
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> waitUntilCompleted({Future<void>? cancel}) =>
      Completer<void>().future;

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class FakeRepository implements CarouselRepository {
  FakeRepository({this.cached = const <WelcomeMediaItem>[], this.synced});

  final List<WelcomeMediaItem> cached;
  List<WelcomeMediaItem>? synced;
  Completer<List<WelcomeMediaItem>>? syncCompleter;
  int syncCalls = 0;

  @override
  AppConfig get config => throw UnimplementedError();

  @override
  Future<void> open() async {}

  @override
  Future<List<WelcomeMediaItem>> loadCached() async => cached;

  @override
  Future<List<WelcomeMediaItem>> sync() async {
    syncCalls++;
    final completer = syncCompleter;
    if (completer != null) {
      return completer.future;
    }
    return synced ?? cached;
  }

  @override
  Future<void> close() async {}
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

class _ThrowingRepository extends FakeRepository {
  @override
  Future<List<WelcomeMediaItem>> sync() async {
    throw StateError('offline');
  }
}

class _BlockingOpenPlayer extends FakePlayer {
  final List<Completer<void>> gates = <Completer<void>>[];

  @override
  Future<void> open(String uri, {bool play = true}) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    opened.add(uri);
  }

  void completeOpen(int index) {
    gates[index].complete();
  }
}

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

  test('untilNextHour menghitung awal jam dinding', () {
    expect(
      untilNextHour(DateTime(2026, 12, 8, 10, 30)),
      const Duration(minutes: 30),
    );
    expect(untilNextHour(DateTime(2026, 12, 8, 10)), const Duration(hours: 1));
  });

  blocTest<MediaCubit, MediaState>(
    'slide image memakai stop dan tidak membuka player',
    build: () {
      player = FakePlayer();
      return MediaCubit(
        items: const <WelcomeMediaItem>[
          WelcomeMediaItem(source: '/tmp/a.png', kind: MediaKind.image),
        ],
        player: player,
      );
    },
    act: (cubit) => cubit.start(),
    verify: (cubit) {
      expect(cubit.state.kind, MediaKind.image);
      expect(player.stopCalls, 1);
      expect(player.opened, isEmpty);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'memakai cache lokal lebih dulu',
    build: () {
      player = FakePlayer();
      return MediaCubit(
        items: items(),
        player: player,
        repository: FakeRepository(
          cached: const <WelcomeMediaItem>[
            WelcomeMediaItem(source: '/tmp/cache.png', kind: MediaKind.image),
          ],
        ),
      );
    },
    act: (cubit) => cubit.start(),
    verify: (cubit) {
      expect(cubit.state.items.single.source, '/tmp/cache.png');
      expect(cubit.state.kind, MediaKind.image);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'hasil sync menggantikan fallback config',
    build: () {
      player = FakePlayer();
      return MediaCubit(
        items: items(),
        player: player,
        repository: FakeRepository(
          synced: const <WelcomeMediaItem>[
            WelcomeMediaItem(source: '/tmp/sync.png', kind: MediaKind.image),
          ],
        ),
      );
    },
    act: (cubit) async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);
    },
    verify: (cubit) {
      expect(cubit.state.items.single.source, '/tmp/sync.png');
    },
  );

  blocTest<MediaCubit, MediaState>(
    'sync mempertahankan slide aktif yang masih ada',
    build: () {
      player = FakePlayer();
      final repository = FakeRepository(
        cached: const <WelcomeMediaItem>[
          WelcomeMediaItem(source: '/tmp/a.png', kind: MediaKind.image),
          WelcomeMediaItem(source: '/tmp/b.png', kind: MediaKind.image),
        ],
      )..syncCompleter = Completer<List<WelcomeMediaItem>>();
      return MediaCubit(
        items: const <WelcomeMediaItem>[],
        player: player,
        repository: repository,
      );
    },
    act: (cubit) async {
      await cubit.start();
      await cubit.next();
      final repository = cubit.repository! as FakeRepository;
      repository.syncCompleter!.complete(const <WelcomeMediaItem>[
        WelcomeMediaItem(source: '/tmp/a.png', kind: MediaKind.image),
        WelcomeMediaItem(source: '/tmp/b.png', kind: MediaKind.image),
        WelcomeMediaItem(source: '/tmp/c.png', kind: MediaKind.image),
      ]);
      await Future<void>.delayed(Duration.zero);
    },
    verify: (cubit) {
      expect(cubit.state.index, 1);
      expect(cubit.state.current?.source, '/tmp/b.png');
      expect(player.stopCalls, 2);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'play setelah sync saat pause membuka slide baru',
    build: () {
      player = FakePlayer();
      final repository = FakeRepository(
        cached: const <WelcomeMediaItem>[
          WelcomeMediaItem(source: '/tmp/a.mp4'),
        ],
      )..syncCompleter = Completer<List<WelcomeMediaItem>>();
      return MediaCubit(
        items: const <WelcomeMediaItem>[],
        player: player,
        repository: repository,
      );
    },
    act: (cubit) async {
      await cubit.start();
      await cubit.pause();
      final repository = cubit.repository! as FakeRepository;
      repository.syncCompleter!.complete(const <WelcomeMediaItem>[
        WelcomeMediaItem(source: '/tmp/b.mp4'),
      ]);
      await Future<void>.delayed(Duration.zero);
      await cubit.play();
    },
    verify: (cubit) {
      expect(cubit.state.current?.source, '/tmp/b.mp4');
      expect(player.opened, <String>['file:///tmp/a.mp4', 'file:///tmp/b.mp4']);
    },
  );

  blocTest<MediaCubit, MediaState>(
    'cache dipertahankan saat sync gagal',
    build: () {
      player = FakePlayer();
      return MediaCubit(
        items: const <WelcomeMediaItem>[
          WelcomeMediaItem(source: '/tmp/cache.png', kind: MediaKind.image),
        ],
        player: player,
        repository: _ThrowingRepository(),
      );
    },
    act: (cubit) async {
      await cubit.start();
      await Future<void>.delayed(Duration.zero);
    },
    verify: (cubit) {
      expect(cubit.state.items.single.source, '/tmp/cache.png');
    },
  );

  blocTest<MediaCubit, MediaState>(
    'previous berputar ke slide sebelumnya dengan wrap-around',
    build: () {
      player = FakePlayer();
      return MediaCubit(items: items(), player: player);
    },
    act: (cubit) async {
      await cubit.start();
      await cubit.previous();
      await cubit.previous();
    },
    verify: (cubit) {
      expect(cubit.state.index, 1);
      expect(player.opened.last, 'https://cdn.example.com/b.mp4');
    },
  );

  test('open lama yang selesai belakangan tidak menimpa sumber aktif', () async {
    final player = _BlockingOpenPlayer();
    final cubit = MediaCubit(items: items(), player: player);
    addTearDown(cubit.close);

    final starting = cubit.start();
    await Future<void>.delayed(Duration.zero);
    player.completeOpen(0);
    await starting;

    final nextToB = cubit.next();
    await Future<void>.delayed(Duration.zero);
    final nextToC = cubit.next();
    await Future<void>.delayed(Duration.zero);
    player.completeOpen(2);
    await nextToC;
    player.completeOpen(1);
    await nextToB;

    await cubit.pause();
    expect(player.gates, hasLength(3));
    await cubit.play();
    expect(player.gates, hasLength(3));
  });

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
