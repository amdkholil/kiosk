import 'dart:io';

/// Menyiapkan library TFLite native untuk `flutter test`.
///
/// `tflite_flutter` mencari library di `<engine>/blobs/`. Saat test, folder itu
/// belum tentu berisi library dari repo. Salin dari `blobs/` bila belum ada.
bool ensureAizooNativeLibrary() {
  final executableDir = Directory(Platform.resolvedExecutable).parent.path;
  final name = Platform.isWindows
      ? 'libtensorflowlite_c-win.dll'
      : 'libtensorflowlite_c-linux.so';
  final target = File('$executableDir/blobs/$name');
  if (target.existsSync()) {
    return true;
  }
  final source = File('blobs/$name');
  if (!source.existsSync()) {
    return false;
  }
  target.parent.createSync(recursive: true);
  source.copySync(target.path);
  return target.existsSync();
}
