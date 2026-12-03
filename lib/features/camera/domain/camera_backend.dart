/// Backend kamera yang dipilih berdasarkan platform dan mode demo.
enum CameraBackend { demo, windows, linux }

/// Menentukan backend kamera tanpa bergantung langsung pada `dart:io`.
///
/// `forceDemo` berasal dari `KIOSK_DEMO`; nilainya selalu menang agar mode
/// demo dapat dipakai di semua platform.
CameraBackend selectCameraBackend({
  required bool isWindows,
  required bool isLinux,
  required bool forceDemo,
}) {
  if (forceDemo) {
    return CameraBackend.demo;
  }
  if (isWindows) {
    return CameraBackend.windows;
  }
  if (isLinux) {
    return CameraBackend.linux;
  }
  return CameraBackend.demo;
}
