import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/ui/theme/kiosk_theme.dart';
import 'core/ui/window/title_bar.dart';
import 'core/config/app_config.dart';
import 'core/config/config_locator.dart';
import 'core/config/config_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installFileLogging();
  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();

  const explicitConfigPath = String.fromEnvironment('KIOSK_CONFIG');
  final locator = ConfigLocator(explicitPath: explicitConfigPath);
  final readPath = await locator.resolveReadPath();
  final writePath = await locator.resolveWritePath();
  final store = JsonConfigStore(readPath: readPath, writePath: writePath);
  final AppConfig config;
  try {
    config = AppConfig.loadFromFile(readPath);
  } on ConfigException catch (error) {
    runApp(ConfigErrorApp(message: error.message));
    return;
  } catch (error) {
    runApp(ConfigErrorApp(message: error.toString()));
    return;
  }

  final initialTheme = config.themeMode == 'light'
      ? KioskThemeData.light
      : KioskThemeData.dark;
  final options = WindowOptions(
    size: const Size(768, 1366),
    center: true,
    title: 'AREA31 - ACCESS',
    backgroundColor: initialTheme.background,
    titleBarStyle: resolveTitleBarStyle(
      fullscreen: config.fullscreen,
      titleBarVisible: config.titleBarVisible,
    ),
    // Fullscreen diterapkan setelah window tampil; kombinasi opsi awal +
    // setFullScreen kadang diabaikan/reset oleh Windows.
    fullScreen: false,
    alwaysOnTop: false,
  );

  try {
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
      if (config.fullscreen) {
        await _ensureFullscreen();
      } else {
        await windowManager.setSize(const Size(768, 1366));
        await windowManager.center();
      }
    });
  } catch (_) {
    // Tetap jalankan aplikasi bila window manager tidak tersedia.
  }

  if (config.fullscreen) {
    await _ensureFullscreen();
  }

  runApp(bootstrapKiosk(config, configStore: store));

  if (config.fullscreen) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensureFullscreen());
    });
    Timer(const Duration(seconds: 2), () {
      unawaited(_ensureFullscreen());
    });
  }

  if (Platform.isLinux) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await windowManager.setIcon('assets/icon.png');
      } catch (_) {
        // Icon opsional; jangan hentikan startup bila gagal dimuat.
      }
    });
  }
}

/// Terapkan fullscreen secara idempoten. Windows kadang mengabaikan
/// `setFullScreen` bila dipanggil sebelum window benar-benar tampil/fokus,
/// jadi statusnya diverifikasi dan dicoba ulang sekali.
Future<void> _ensureFullscreen() async {
  try {
    if (!await windowManager.isFullScreen()) {
      await windowManager.setFullScreen(true);
    }
    await windowManager.setAlwaysOnTop(true);
    if (!await windowManager.isFullScreen()) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await windowManager.setFullScreen(true);
    }
  } catch (_) {
    // Window manager opsional; jangan hentikan startup.
  }
}
