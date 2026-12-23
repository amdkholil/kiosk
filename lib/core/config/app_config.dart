import 'dart:convert';
import 'dart:io';

import 'welcome_media_item.dart';

class ConfigException implements Exception {
  ConfigException(this.message);

  final String message;

  @override
  String toString() => 'ConfigException: $message';
}

class FaceThresholds {
  const FaceThresholds({
    required this.minFaceSizeRatio,
    required this.minDetectionConfidence,
    required this.minEyeContrast,
    required this.minLowerFaceVisibility,
    required this.uncertainBand,
  });

  final double minFaceSizeRatio;
  final double minDetectionConfidence;
  final double minEyeContrast;
  final double minLowerFaceVisibility;
  final double uncertainBand;

  factory FaceThresholds.fromJson(Map<String, dynamic>? json) {
    final source = json ?? const <String, dynamic>{};
    return FaceThresholds(
      minFaceSizeRatio: _readDouble(source, 'min_face_size_ratio', 0.08),
      minDetectionConfidence: _readDouble(
        source,
        'min_detection_confidence',
        0.5,
      ),
      minEyeContrast: _readDouble(source, 'min_eye_contrast', 0.15),
      minLowerFaceVisibility: _readDouble(
        source,
        'min_lower_face_visibility',
        0.35,
      ),
      uncertainBand: _readDouble(source, 'uncertain_band', 0.6),
    );
  }

  void validate() {
    _requireUnitRange('min_face_size_ratio', minFaceSizeRatio);
    _requireUnitRange('min_detection_confidence', minDetectionConfidence);
    _requireUnitRange('min_eye_contrast', minEyeContrast);
    _requireUnitRange('min_lower_face_visibility', minLowerFaceVisibility);
    _requireUnitRange('uncertain_band', uncertainBand);
  }
}

class AppConfig {
  const AppConfig({
    required this.version,
    required this.crmBaseUrl,
    required this.username,
    required this.password,
    required this.scannerPort,
    required this.scannerBaudRate,
    required this.idleTimeout,
    required this.cameraIndex,
    required this.cameraWidth,
    required this.cameraHeight,
    required this.cameraMirror,
    required this.fullscreen,
    required this.titleBarVisible,
    required this.welcomeVideoPath,
    required this.welcomeMedia,
    required this.faceDetectorModelPath,
    required this.maskModelPath,
    required this.thresholds,
    required this.validationWindow,
    required this.minValidationFrames,
    required this.passRatio,
    required this.shadowMode,
    required this.notificationsEnabled,
    required this.ntfyUrl,
    required this.ntfyTopic,
    required this.requestTimeout,
    required this.maxGetRetries,
    required this.manualEntryEnabled,
    required this.manualEntryVisible,
    required this.faceLandmarkLabels,
    required this.faceOverlayEnabled,
    required this.themeMode,
    required this.tlsSkipVerify,
  });

  final int version;
  final Uri crmBaseUrl;
  final String? username;
  final String? password;
  final String? scannerPort;
  final int scannerBaudRate;
  final Duration idleTimeout;
  final int cameraIndex;
  final int cameraWidth;
  final int cameraHeight;

  /// Mirror horizontal untuk preview kamera + overlay wajah; foto capture
  /// ke CRM tetap orientasi asli.
  final bool cameraMirror;
  final bool fullscreen;
  final bool titleBarVisible;
  final String welcomeVideoPath;
  final List<WelcomeMediaItem> welcomeMedia;
  final String faceDetectorModelPath;
  final String maskModelPath;
  final FaceThresholds thresholds;
  final Duration validationWindow;
  final int minValidationFrames;
  final double passRatio;
  final bool shadowMode;
  final bool notificationsEnabled;
  final String? ntfyUrl;
  final String? ntfyTopic;
  final Duration requestTimeout;
  final int maxGetRetries;
  final bool manualEntryEnabled;
  final bool manualEntryVisible;

  /// Menggambar titik + label landmark (mata, hidung, mulut) di overlay
  /// kamera. Bantuan teknisi; default mati agar layar pengunjung tetap bersih.
  final bool faceLandmarkLabels;

  /// Kotak wajah (+label landmark bila aktif) di overlay kamera.
  /// Default mati; badge status wajah tetap live.
  final bool faceOverlayEnabled;

  /// `dark` atau `light`. Dibaca sekali saat startup; perubahan runtime
  /// disimpan kembali ke config oleh saklar tema.
  final String themeMode;

  /// `true` = bypass verifikasi sertifikat TLS (tidak aman, untuk darurat).
  /// Default `false` (verifikasi ketat; root SSL.com tetap ditambahkan).
  final bool tlsSkipVerify;

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final version = _readInt(json, 'version', 1);
    final rawBaseUrl = _readString(json, 'crm_base_url');
    final parsedBaseUrl = Uri.tryParse(rawBaseUrl);
    if (parsedBaseUrl == null ||
        !parsedBaseUrl.hasScheme ||
        parsedBaseUrl.host.isEmpty ||
        !(parsedBaseUrl.scheme == 'http' || parsedBaseUrl.scheme == 'https')) {
      throw ConfigException(
        'Field "crm_base_url" harus berupa URL http/https yang valid',
      );
    }
    final normalizedBaseUrl = parsedBaseUrl.path.endsWith('/')
        ? parsedBaseUrl
        : parsedBaseUrl.replace(path: '${parsedBaseUrl.path}/');

    final username = _readNullableString(json, 'username');
    final password = _readNullableString(json, 'password');
    if ((username == null) != (password == null)) {
      throw ConfigException(
        'Field "username" dan "password" harus diisi bersama-sama',
      );
    }

    final welcomeVideoPath = _readString(
      json,
      'welcome_video_path',
      fallback: 'assets/video/intro.mp4',
    );
    final welcomeMedia = _readWelcomeMedia(json, welcomeVideoPath);
    final config = AppConfig(
      version: version,
      crmBaseUrl: normalizedBaseUrl,
      username: username,
      password: password,
      scannerPort: _readNullableString(json, 'scanner_port'),
      scannerBaudRate: _readInt(json, 'scanner_baud_rate', 9600),
      idleTimeout: Duration(
        milliseconds: _readInt(json, 'idle_timeout_ms', 7000),
      ),
      cameraIndex: _readInt(json, 'camera_index', 0),
      cameraWidth: _readInt(json, 'camera_width', 640),
      cameraHeight: _readInt(json, 'camera_height', 480),
      cameraMirror: _readBool(json, 'camera_mirror', false),
      fullscreen: _readBool(json, 'fullscreen', true),
      titleBarVisible: _readBool(json, 'title_bar_visible', false),
      welcomeVideoPath: welcomeVideoPath,
      welcomeMedia: welcomeMedia,
      faceDetectorModelPath: _readString(
        json,
        'face_detector_model_path',
        fallback: 'assets/models/face_detection_short_range.tflite',
      ),
      maskModelPath: _readString(
        json,
        'mask_model_path',
        fallback: 'assets/models/face_mask.tflite',
      ),
      thresholds: FaceThresholds.fromJson(_readMap(json, 'face_thresholds')),
      validationWindow: Duration(
        milliseconds: _readInt(json, 'validation_window_ms', 1800),
      ),
      minValidationFrames: _readInt(json, 'min_validation_frames', 5),
      passRatio: _readDouble(json, 'pass_ratio', 0.6),
      shadowMode: _readBool(json, 'shadow_mode', false),
      notificationsEnabled: _readBool(json, 'notifications_enabled', true),
      ntfyUrl: _readNullableString(json, 'ntfy_url') ?? 'https://ntfy.sh/',
      ntfyTopic: _readNullableString(json, 'ntfy_topic') ?? 'kiosK2',
      requestTimeout: Duration(
        milliseconds: _readInt(json, 'request_timeout_ms', 8000),
      ),
      maxGetRetries: _readInt(json, 'max_get_retries', 2),
      manualEntryEnabled: _readBool(json, 'manual_entry_enabled', true),
      manualEntryVisible: _readBool(json, 'manual_entry_visible', false),
      faceLandmarkLabels: _readBool(json, 'face_landmark_labels', false),
      faceOverlayEnabled: _readBool(json, 'face_overlay_enabled', false),
      themeMode: _readThemeMode(json),
      tlsSkipVerify: _readBool(json, 'tls_skip_verify', false),
    );
    config.validate();
    return config;
  }

  static AppConfig loadFromString(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw ConfigException('JSON tidak valid: ${error.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw ConfigException('Konfigurasi harus berupa objek JSON');
    }
    return AppConfig.fromJson(decoded);
  }

  static AppConfig loadFromFile(String path) {
    final file = File(path);
    if (!file.existsSync()) {
      throw ConfigException('File konfigurasi tidak ditemukan: $path');
    }
    return AppConfig.loadFromString(file.readAsStringSync());
  }

  void validate() {
    if (version < 1) {
      throw ConfigException('Field "version" harus >= 1');
    }
    if (idleTimeout <= Duration.zero) {
      throw ConfigException('Field "idle_timeout_ms" harus > 0');
    }
    if (validationWindow <= Duration.zero) {
      throw ConfigException('Field "validation_window_ms" harus > 0');
    }
    if (minValidationFrames < 1) {
      throw ConfigException('Field "min_validation_frames" harus >= 1');
    }
    if (requestTimeout <= Duration.zero) {
      throw ConfigException('Field "request_timeout_ms" harus > 0');
    }
    if (cameraWidth <= 0 || cameraHeight <= 0) {
      throw ConfigException('Ukuran kamera harus > 0');
    }
    if (scannerBaudRate <= 0) {
      throw ConfigException('Field "scanner_baud_rate" harus > 0');
    }
    if (maxGetRetries < 0) {
      throw ConfigException('Field "max_get_retries" harus >= 0');
    }
    _requireUnitRange('pass_ratio', passRatio);
    thresholds.validate();
    if (welcomeVideoPath.trim().isEmpty) {
      throw ConfigException('Field "welcome_video_path" wajib diisi');
    }
    if (faceDetectorModelPath.trim().isEmpty) {
      throw ConfigException('Field "face_detector_model_path" wajib diisi');
    }
    if (maskModelPath.trim().isEmpty) {
      throw ConfigException('Field "mask_model_path" wajib diisi');
    }
    if (themeMode != 'dark' && themeMode != 'light') {
      throw ConfigException(
        'Field "theme_mode" harus "dark" atau "light"',
      );
    }
  }
}

String _readThemeMode(Map<String, dynamic> json) {
  final value = json['theme_mode'];
  if (value == null) {
    return 'dark';
  }
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'dark' || normalized == 'light') {
      return normalized;
    }
  }
  throw ConfigException('Field "theme_mode" harus "dark" atau "light"');
}

void _requireUnitRange(String field, double value) {
  if (value < 0 || value > 1) {
    throw ConfigException('Field "$field" harus berada di antara 0 dan 1');
  }
}

String _readString(Map<String, dynamic> json, String key, {String? fallback}) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  if (fallback != null) {
    return fallback;
  }
  throw ConfigException('Field "$key" wajib diisi');
}

String? _readNullableString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  throw ConfigException('Field "$key" harus berupa teks');
}

int _readInt(Map<String, dynamic> json, String key, int fallback) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw ConfigException('Field "$key" harus berupa angka');
}

double _readDouble(Map<String, dynamic> json, String key, double fallback) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is num) {
    return value.toDouble();
  }
  throw ConfigException('Field "$key" harus berupa angka');
}

bool _readBool(Map<String, dynamic> json, String key, bool fallback) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is bool) {
    return value;
  }
  if (value == 1 || value == '1' || value == 'true') {
    return true;
  }
  if (value == 0 || value == '0' || value == 'false') {
    return false;
  }
  throw ConfigException('Field "$key" harus berupa boolean');
}

Map<String, dynamic>? _readMap(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  throw ConfigException('Field "$key" harus berupa objek');
}

List<WelcomeMediaItem> _readWelcomeMedia(
  Map<String, dynamic> json,
  String legacyPath,
) {
  final raw = json['welcome_media'];
  if (raw == null) {
    return <WelcomeMediaItem>[WelcomeMediaItem(source: legacyPath)];
  }
  if (raw is! List) {
    throw ConfigException('Field "welcome_media" harus berupa array');
  }
  if (raw.isEmpty) {
    return <WelcomeMediaItem>[WelcomeMediaItem(source: legacyPath)];
  }

  final items = <WelcomeMediaItem>[];
  for (var index = 0; index < raw.length; index++) {
    final entry = raw[index];
    if (entry is! Map) {
      throw ConfigException('Field "welcome_media[$index]" harus berupa objek');
    }
    final map = entry.map((k, v) => MapEntry(k.toString(), v));
    final field = 'welcome_media[$index].source';
    final source = _readRequiredText(map, 'source', field);
    _validateMediaSource(source, field);
    final durationMs = _readInt(map, 'duration_ms', 12000);
    if (durationMs < 3000) {
      throw ConfigException(
        'Field "welcome_media[$index].duration_ms" harus >= 3000',
      );
    }
    final mediaType = _readOptionalText(map, 'media_type') ?? 'video';
    if (mediaType != 'image' && mediaType != 'video') {
      throw ConfigException(
        'Field "welcome_media[$index].media_type" harus "image" atau "video"',
      );
    }
    items.add(
      WelcomeMediaItem(
        source: source,
        poster: _readOptionalText(map, 'poster'),
        title: _readOptionalText(map, 'title'),
        subtitle: _readOptionalText(map, 'subtitle'),
        duration: Duration(milliseconds: durationMs),
        kind: mediaType == 'image' ? MediaKind.image : MediaKind.video,
      ),
    );
  }
  return items;
}

String _readRequiredText(Map<String, dynamic> json, String key, String field) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  throw ConfigException('Field "$field" wajib diisi');
}

String? _readOptionalText(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  throw ConfigException('Field "$key" harus berupa teks');
}

void _validateMediaSource(String source, String field) {
  final lower = source.toLowerCase();
  if (lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('file://') ||
      source.startsWith('assets/')) {
    return;
  }
  if (RegExp(r'^[A-Za-z]:[\\/]').hasMatch(source) || source.startsWith('/')) {
    return;
  }
  throw ConfigException(
    'Field "$field" harus berupa path aset, file, atau URL http/https',
  );
}
