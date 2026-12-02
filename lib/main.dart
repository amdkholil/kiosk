import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/ui/theme/design_tokens.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();

  const configPath = String.fromEnvironment(
    'KIOSK_CONFIG',
    defaultValue: 'config/kiosk_config.json',
  );
  final resolvedConfigPath = _resolveConfigPath(configPath);
  final AppConfig config;
  try {
    config = AppConfig.loadFromFile(resolvedConfigPath);
  } on ConfigException catch (error) {
    runApp(ConfigErrorApp(message: error.message));
    return;
  } catch (error) {
    runApp(ConfigErrorApp(message: error.toString()));
    return;
  }

  final options = WindowOptions(
    size: const Size(768, 1366),
    center: true,
    title: 'AREA31 - ACCESS',
    backgroundColor: KioskPalette.background,
    titleBarStyle: TitleBarStyle.hidden,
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

  runApp(bootstrapKiosk(config));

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

/// Cari file konfigurasi relatif terhadap working directory, lalu folder exe.
///
/// Saat aplikasi Windows dijalankan lewat shortcut, working directory bisa
/// berbeda dari folder aplikasi. Fallback ini membuat `config/kiosk_config.json`
/// tetap ditemukan di samping `rebuild_flutter.exe`.
String _resolveConfigPath(String path) {
  if (File(path).existsSync()) {
    return path;
  }
  if (File(path).isAbsolute) {
    return path;
  }
  final exeDir = File(Platform.resolvedExecutable).parent;
  final candidate = File(
    '${exeDir.path}${Platform.pathSeparator}'
    '${path.replaceAll('/', Platform.pathSeparator)}',
  );
  if (candidate.existsSync()) {
    return candidate.path;
  }
  return path;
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
