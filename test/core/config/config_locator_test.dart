import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rebuild_flutter/core/config/config_locator.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('config_locator_');
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  test('KIOSK_CONFIG menang atas semua path', () async {
    final locator = ConfigLocator(
      explicitPath: '/custom/kiosk.json',
      userDirectory: root,
      executableDirectory: root,
      workingDirectory: root.path,
    );

    expect(await locator.resolveReadPath(), '/custom/kiosk.json');
    expect(await locator.resolveWritePath(), '/custom/kiosk.json');
  });

  test('user config dipakai bila ada', () async {
    final userDir = Directory(p.join(root.path, 'users'));
    final userFile = File(
      p.join(userDir.path, 'AREA31 Kiosk', 'kiosk_config.json'),
    );
    await userFile.parent.create(recursive: true);
    await userFile.writeAsString('{}');

    final locator = ConfigLocator(
      userDirectory: userDir,
      executableDirectory: root,
      workingDirectory: root.path,
    );

    expect(await locator.resolveReadPath(), userFile.path);
    expect(await locator.resolveWritePath(), userFile.path);
  });

  test('fallback ke working dir lalu executable', () async {
    final userDir = Directory(p.join(root.path, 'users'));
    final workingFile = File(p.join(root.path, 'config', 'kiosk_config.json'));
    await workingFile.parent.create(recursive: true);
    await workingFile.writeAsString('{}');

    final locator = ConfigLocator(
      userDirectory: userDir,
      executableDirectory: root,
      workingDirectory: root.path,
    );

    expect(await locator.resolveReadPath(), workingFile.path);
    expect(
      await locator.resolveWritePath(),
      p.join(userDir.path, 'AREA31 Kiosk', 'kiosk_config.json'),
    );
  });
}
