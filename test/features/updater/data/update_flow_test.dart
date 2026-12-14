import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/updater/data/update_downloader.dart';
import 'package:rebuild_flutter/features/updater/data/update_launcher.dart';
import 'package:rebuild_flutter/features/updater/data/github_releases_client.dart';

class _ExitCalled {
  _ExitCalled(this.code);

  final int code;
}

void main() {
  test('parseChecksum menerima format sha256sum dan hash polos', () {
    expect(
      UpdateDownloader.parseChecksum(
        'abc1230000000000000000000000000000000000000000000000000000000000  setup.exe\n',
      ),
      'abc1230000000000000000000000000000000000000000000000000000000000',
    );
    expect(
      UpdateDownloader.parseChecksum(
        'ABC1230000000000000000000000000000000000000000000000000000000000',
      ),
      'abc1230000000000000000000000000000000000000000000000000000000000',
    );
    expect(UpdateDownloader.parseChecksum('bukan-hash'), isNull);
    expect(UpdateDownloader.parseChecksum(''), isNull);
  });

  test('verifyFile cocok, beda isi gagal, hilang gagal', () async {
    final directory = await Directory.systemTemp.createTemp('updater_test');
    try {
      final file = File('${directory.path}/a.bin');
      await file.writeAsBytes(<int>[1, 2, 3, 4, 5]);
      final expected = sha256.convert(<int>[1, 2, 3, 4, 5]).toString();

      expect(await UpdateDownloader.verifyFile(file, expected), isTrue);
      expect(
        await UpdateDownloader.verifyFile(
          file,
          '0000000000000000000000000000000000000000000000000000000000000000',
        ),
        isFalse,
      );
      expect(
        await UpdateDownloader.verifyFile(
          File('${directory.path}/hilang.bin'),
          expected,
        ),
        isFalse,
      );
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('launcher menolak file hilang tanpa jalan dan tanpa exit', () async {
    var ran = false;
    var exited = false;
    final launcher = UpdateLauncher(
      runner: (exe, args, {mode = ProcessStartMode.detached}) async {
        ran = true;
      },
      exiter: (code) {
        exited = true;
        throw _ExitCalled(code);
      },
    );
    await expectLater(
      launcher.launchAndExit('/tidak/ada/setup.exe'),
      throwsA(isA<UpdateException>()),
    );
    expect(ran, isFalse);
    expect(exited, isFalse);
  });

  test('launcher menjalankan installer lalu exit(0)', () async {
    final directory = await Directory.systemTemp.createTemp('updater_test');
    try {
      final setup = File('${directory.path}/setup.exe');
      await setup.writeAsBytes(<int>[0]);
      String? launched;
      int? exitCode;
      final launcher = UpdateLauncher(
        runner: (exe, args, {mode = ProcessStartMode.detached}) async {
          launched = exe;
        },
        exiter: (code) {
          exitCode = code;
          throw _ExitCalled(code);
        },
      );
      await expectLater(
        launcher.launchAndExit(setup.path),
        throwsA(isA<_ExitCalled>()),
      );
      expect(launched, setup.path);
      expect(exitCode, 0);
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
