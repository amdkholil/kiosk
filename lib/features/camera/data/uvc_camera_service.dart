import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ffi_uvc/flutter_ffi_uvc.dart';
import 'package:image/image.dart' as img;

import '../../../core/config/app_config.dart';
import '../../face/domain/gray_image.dart';
import '../domain/camera_frame.dart';
import '../domain/camera_service.dart';
import 'linux_camera_modes.dart';

/// Transform capture tanpa mirror horizontal; rotasi/vertikal dipertahankan.
UvcPreviewTransform unmirroredCaptureTransform(UvcPreviewTransform preview) {
  return preview.copyWith(flipHorizontal: false);
}

/// Kamera UVC/USB untuk Linux dan Windows.
///
/// Lifecycle mengikuti [CameraService]: [initialize] membuka kamera pertama
/// yang dipilih lewat `camera_index`, [capture] mengambil JPEG dari frame
/// terbaru, dan [dispose] melepas texture serta koneksi USB.
class UvcCameraService implements CameraService {
  UvcCameraService({required this.config, UvcCamera? camera})
    : _camera = camera ?? UvcCamera();

  final AppConfig config;
  final UvcCamera _camera;
  final _CameraNotifier _notifier = _CameraNotifier();

  bool _ready = false;
  bool _previewing = false;
  bool _initializing = false;
  bool _disposed = false;
  String? _errorMessage;
  int? _textureId;
  UvcCameraMode? _mode;
  Future<void> _previewQueue = Future<void>.value();
  Completer<void>? _initDone;
  Future<void>? _disposeFuture;

  Future<void> _enqueuePreview(Future<void> Function() action) {
    final next = _previewQueue.then((_) => action());
    _previewQueue = next.then((_) {}, onError: (_) {});
    return next;
  }

  @override
  Listenable get listenable => _notifier;

  @override
  bool get isReady => _ready;

  @override
  bool get isPreviewing => _ready && _previewing;

  @override
  String? get errorMessage => _errorMessage;

  Future<bool> _abortIfDisposed() async => _disposed;

  @override
  Future<void> initialize() async {
    if (_disposed || _initializing || _ready) {
      return;
    }
    _initializing = true;
    _errorMessage = null;
    _notifier.notify();
    final initDone = _initDone = Completer<void>();

    try {
      final devices = await _camera.listUsbDevices();
      if (await _abortIfDisposed()) {
        return;
      }
      debugPrint('UVC devices found: ${devices.length}');
      if (devices.isEmpty) {
        _errorMessage =
            'Kamera USB tidak ditemukan. Pastikan kamera terpasang lalu tekan Coba lagi.';
        debugPrint('UVC init failed: $_errorMessage');
        return;
      }

      final maxIndex = devices.length - 1;
      if (config.cameraIndex < 0 || config.cameraIndex > maxIndex) {
        debugPrint(
          'UVC camera_index ${config.cameraIndex} di luar jangkauan '
          '0..$maxIndex, memakai ${config.cameraIndex.clamp(0, maxIndex)}.',
        );
      }
      final index = config.cameraIndex.clamp(0, maxIndex).toInt();
      final device = devices[index];
      if (!device.hasPermission) {
        _errorMessage =
            'Izin akses kamera USB belum diberikan untuk ${device.displayName}. '
            'Jalankan aturan udev untuk vendor/product kamera.';
        debugPrint('UVC init failed: $_errorMessage');
        return;
      }

      await _camera.openUsbDevice(device.deviceId);
      if (await _abortIfDisposed()) {
        return;
      }
      final textureId = await _camera.createPreviewTexture();
      _textureId = textureId;
      if (await _abortIfDisposed()) {
        return;
      }
      final modes = _camera.supportedModes();
      if (modes.isEmpty) {
        throw StateError('Kamera tidak melaporkan mode preview');
      }

      final candidates = orderLinuxCameraModes(
        modes,
        targetWidth: config.cameraWidth,
        targetHeight: config.cameraHeight,
      );
      final result = await _camera.startPreviewAuto(
        candidates: candidates,
        preference: UvcAutoPreviewPreference.quality,
        maxCandidates: 8,
      );
      if (await _abortIfDisposed()) {
        return;
      }
      if (!result.success || result.mode == null) {
        final reason = result.attempts.isEmpty
            ? 'tidak ada mode kamera'
            : (result.attempts.last.lastError ?? 'mode kamera gagal');
        throw StateError('Kamera gagal memulai preview: $reason');
      }

      final mode = result.mode!;
      await _camera.attachPreviewTexture(
        textureId,
        width: mode.width,
        height: mode.height,
      );
      if (await _abortIfDisposed()) {
        return;
      }
      // Terapkan setting mirror sebelum kamera dianggap siap, agar preview
      // native dan latestFrame() (overlay wajah) memakai orientasi sama.
      _camera.setPreviewTransform(
        _camera.previewTransform.copyWith(
          flipHorizontal: config.cameraMirror,
        ),
      );
      // Opsi B: pilih mode memakai preview sementara, lalu hentikan stream.
      // Device USB tetap terbuka agar aktivasi berikutnya cepat.
      try {
        await _camera.stopPreview();
      } catch (_) {
        // Tetap lanjut; stream akan dihentikan ulang saat aktivasi berikutnya.
      }
      _previewing = false;
      if (await _abortIfDisposed()) {
        return;
      }
      _mode = mode;
      _ready = true;
      _errorMessage = null;
    } on UvcException catch (error) {
      _errorMessage = _describeUvcError(error);
      debugPrint('UVC init failed: $_errorMessage');
      if (!_disposed) {
        await _cleanupResources();
      }
    } on PlatformException catch (error) {
      _errorMessage =
          'Kamera error: ${error.message ?? error.code}. Coba lagi atau restart aplikasi.';
      debugPrint('UVC init failed: $_errorMessage');
      if (!_disposed) {
        await _cleanupResources();
      }
    } catch (error) {
      _errorMessage = 'Kamera error: $error. Coba lagi.';
      debugPrint('UVC init failed: $_errorMessage');
      if (!_disposed) {
        await _cleanupResources();
      }
    } finally {
      _initializing = false;
      if (identical(_initDone, initDone)) {
        _initDone = null;
      }
      initDone.complete();
      if (!_disposed) {
        _notifier.notify();
      }
    }
  }

  /// Coba inisialisasi ulang. Aman dipanggil berulang dari UI atau backoff.
  Future<void> retry() async {
    if (_disposed || _ready || _initializing) {
      return;
    }
    await initialize();
  }

  @override
  Future<void> activatePreview() {
    return _enqueuePreview(() async {
      if (_disposed || !_ready || _previewing) {
        return;
      }
      try {
        final mode = _mode;
        if (mode == null) {
          throw StateError('Mode kamera belum tersedia');
        }
        final textureId = _textureId;
        if (textureId != null) {
          await _camera.attachPreviewTexture(
            textureId,
            width: mode.width,
            height: mode.height,
          );
        }
        var result = await _camera.startPreview(mode);
        if (!result.success) {
          final auto = await _camera.startPreviewAuto(
            candidates: orderLinuxCameraModes(
              _camera.supportedModes(),
              targetWidth: config.cameraWidth,
              targetHeight: config.cameraHeight,
            ),
            preference: UvcAutoPreviewPreference.quality,
            maxCandidates: 8,
          );
          if (!auto.success || auto.mode == null) {
            throw StateError('Kamera gagal memulai preview');
          }
          _mode = auto.mode;
          if (textureId != null) {
            await _camera.attachPreviewTexture(
              textureId,
              width: auto.mode!.width,
              height: auto.mode!.height,
            );
          }
        }
        if (_disposed || !_ready) {
          try {
            await _camera.stopPreview();
          } catch (_) {}
          _previewing = false;
          return;
        }
        _previewing = true;
        _errorMessage = null;
      } on UvcException catch (error) {
        await _stopAfterPreviewError();
        _errorMessage = _describeUvcError(error);
        debugPrint('UVC preview failed: $_errorMessage');
      } on PlatformException catch (error) {
        await _stopAfterPreviewError();
        _errorMessage =
            'Kamera error: ${error.message ?? error.code}. Coba lagi atau restart aplikasi.';
        debugPrint('UVC preview failed: $_errorMessage');
      } catch (error) {
        await _stopAfterPreviewError();
        _errorMessage = 'Kamera error: $error. Coba lagi.';
        debugPrint('UVC preview failed: $_errorMessage');
      } finally {
        if (!_disposed) {
          _notifier.notify();
        }
      }
    });
  }

  Future<void> _stopAfterPreviewError() async {
    _previewing = false;
    try {
      await _camera.stopPreview();
    } catch (_) {
      // Stream mungkin belum sempat menyala.
    }
  }

  @override
  Future<void> deactivatePreview() {
    return _enqueuePreview(() async {
      if (_disposed) {
        return;
      }
      if (!_previewing && !_camera.isPreviewing) {
        return;
      }
      try {
        await _camera.stopPreview();
      } catch (_) {
        // Stream mungkin sudah berhenti.
      }
      _previewing = false;
      if (!_disposed) {
        _notifier.notify();
      }
    });
  }

  @override
  Future<CameraCapture> capture({bool includeGray = true}) async {
    if (!_ready ||
        !_previewing ||
        _textureId == null ||
        !_camera.isPreviewing) {
      throw StateError('Camera is not ready');
    }

    final picture = _camera.takePicture(
      quality: 90,
      transform: unmirroredCaptureTransform(_camera.previewTransform),
    );
    if (picture == null) {
      throw StateError('Failed to capture photo');
    }

    return CameraCapture(
      photo: CapturedPhoto(bytes: picture.jpegBytes, mimeType: 'image/jpeg'),
      gray: includeGray ? _decodeGray(picture.jpegBytes) : null,
      capturedAt: DateTime.now(),
    );
  }

  GrayImage _decodeGray(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Failed to decode camera photo');
    }
    final resized = decoded.width > config.cameraWidth
        ? img.copyResize(decoded, width: config.cameraWidth)
        : decoded;
    final grayImage = img.grayscale(resized);
    final raw = grayImage.getBytes();
    final width = grayImage.width;
    final height = grayImage.height;
    final pixels = Uint8List(width * height);
    if (raw.length == pixels.length) {
      pixels.setAll(0, raw);
    } else {
      final stride = raw.length ~/ pixels.length;
      for (var index = 0; index < pixels.length; index++) {
        pixels[index] = raw[index * stride];
      }
    }
    return GrayImage(width: width, height: height, pixels: pixels);
  }

  @override
  CameraLiveFrame? latestFrame() {
    if (!_ready || !_previewing || _textureId == null || !_camera.isPreviewing) {
      return null;
    }
    final frame = _camera.copyLatestFrameTransformed(_camera.previewTransform);
    if (frame == null) {
      return null;
    }
    return CameraLiveFrame(
      width: frame.width,
      height: frame.height,
      rgbaBytes: frame.rgbaBytes,
      capturedAt: DateTime.now(),
    );
  }

  @override
  Widget buildPreview() {
    final textureId = _textureId;
    if (!_ready || textureId == null) {
      return const SizedBox.shrink();
    }
    return Texture(textureId: textureId);
  }

  @override
  Future<void> dispose() => _disposeFuture ??= _disposeOnce();

  Future<void> _disposeOnce() async {
    _disposed = true;
    _ready = false;
    final initDone = _initDone;
    if (initDone != null) {
      await initDone.future;
    }
    // Tunggu aktivasi preview yang sedang berjalan, lalu bersihkan resource
    // native secara berurutan agar tidak ada panggilan yang bertabrakan.
    await _enqueuePreview(_cleanupResources);
    try {
      await _camera.dispose();
    } catch (_) {
      // Sesi native mungkin sudah dilepas.
    }
    _notifier.dispose();
  }

  Future<void> _cleanupResources() async {
    _ready = false;
    _previewing = false;
    final textureId = _textureId;
    _textureId = null;
    _mode = null;

    try {
      await _camera.stopPreview();
    } catch (_) {
      // Kamera mungkin belum pernah mulai; lanjutkan cleanup.
    }
    if (textureId != null) {
      try {
        await _camera.disposePreviewTexture(textureId);
      } catch (_) {
        // Texture mungkin sudah dilepas.
      }
    }
    try {
      await _camera.closeUsbDevice();
    } catch (_) {
      // Device mungkin sudah tertutup.
    }
  }

  String _describeUvcError(UvcException error) {
    switch (error.code) {
      case UvcErrorCode.access:
        return 'Akses kamera USB ditolak. Periksa izin udev untuk kamera lalu coba lagi.';
      case UvcErrorCode.noDevice:
        return 'Kamera USB tidak ditemukan atau sudah dicabut. Pasang kembali lalu coba lagi.';
      case UvcErrorCode.busy:
        return 'Kamera sedang dipakai aplikasi lain. Tutup aplikasi lain lalu coba lagi.';
      case UvcErrorCode.timeout:
        return 'Kamera tidak merespons. Cabut-pasang kamera lalu coba lagi.';
      default:
        final detail = error.message.isEmpty ? error.code.name : error.message;
        return 'Kamera error: $detail. Coba lagi.';
    }
  }
}

class _CameraNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
