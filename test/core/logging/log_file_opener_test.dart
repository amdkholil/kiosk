import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/logging/log_file_opener.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('log_file_opener_test');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('membuka file log terbaru dengan xdg-open di Linux', () async {
    final older = File(p.join(tempDir.path, 'kiosk-2026-12-21.log'))
      ..writeAsStringSync('lama');
    final latest = File(p.join(tempDir.path, 'kiosk-2026-12-22.log'))
      ..writeAsStringSync('baru');
    String? executable;
    List<String>? arguments;

    await openLatestLog(
      directory: tempDir,
      isWindows: false,
      starter: (String exe, List<String> args) async {
        executable = exe;
        arguments = args;
      },
    );

    expect(executable, 'xdg-open');
    expect(arguments, <String>[latest.path]);
    expect(arguments, isNot(contains(older.path)));
  });

  test('membuka file log terbaru lewat cmd start di Windows', () async {
    final latest = File(p.join(tempDir.path, 'kiosk-2026-12-22.log'))
      ..writeAsStringSync('baru');
    String? executable;
    List<String>? arguments;

    await openLatestLog(
      directory: tempDir,
      isWindows: true,
      starter: (String exe, List<String> args) async {
        executable = exe;
        arguments = args;
      },
    );

    expect(executable, 'cmd.exe');
    expect(arguments, <String>['/c', 'start', '', latest.path]);
  });

  test('tanpa file log membuka folder log dan membuatnya bila perlu', () async {
    final missingDir = Directory(p.join(tempDir.path, 'belum-ada', 'logs'));
    String? executable;
    List<String>? arguments;

    await openLatestLog(
      directory: missingDir,
      isWindows: true,
      starter: (String exe, List<String> args) async {
        executable = exe;
        arguments = args;
      },
    );

    expect(missingDir.existsSync(), isTrue);
    expect(executable, 'explorer.exe');
    expect(arguments, <String>[missingDir.path]);
  });
}
