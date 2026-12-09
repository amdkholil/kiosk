import 'package:window_manager/window_manager.dart';

/// Title bar mengikuti mode jendela.
///
/// Fullscreen selalu tanpa title bar. Jika tidak fullscreen, title bar hanya
/// ditampilkan ketika `titleBarVisible` bernilai true.
TitleBarStyle resolveTitleBarStyle({
  required bool fullscreen,
  required bool titleBarVisible,
}) {
  if (fullscreen || !titleBarVisible) {
    return TitleBarStyle.hidden;
  }
  return TitleBarStyle.normal;
}
