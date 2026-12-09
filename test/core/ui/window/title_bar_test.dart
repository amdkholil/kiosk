import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/ui/window/title_bar.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  test('fullscreen selalu tanpa title bar', () {
    expect(
      resolveTitleBarStyle(fullscreen: true, titleBarVisible: true),
      TitleBarStyle.hidden,
    );
  });

  test('title bar tampil hanya saat tidak fullscreen dan diaktifkan', () {
    expect(
      resolveTitleBarStyle(fullscreen: false, titleBarVisible: true),
      TitleBarStyle.normal,
    );
    expect(
      resolveTitleBarStyle(fullscreen: false, titleBarVisible: false),
      TitleBarStyle.hidden,
    );
  });
}
