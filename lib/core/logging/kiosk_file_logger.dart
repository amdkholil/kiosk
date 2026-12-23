import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Logger file harian untuk kiosk.
///
/// Menulis ke `logs/kiosk-YYYY-MM-DD.log`, meredaksi nilai sensitif,
/// memotong baris panjang, dan menghapus file log yang lebih tua dari
/// [retentionDays]. Semua operasi I/O bersifat fail-safe: kegagalan tidak
/// pernah melempar exception ke pemanggil.
class KioskFileLogger {
  KioskFileLogger({
    Directory? directory,
    DateTime Function()? clock,
    this.retentionDays = 7,
    this.maxMessageLength = 2048,
    this.maxFileBytes = 10 * 1024 * 1024,
  }) : _directory = directory,
       _clock = clock ?? DateTime.now,
       _enabled = true;

  KioskFileLogger.disabled({Directory? directory})
    : _directory = directory,
      _clock = DateTime.now,
      retentionDays = 7,
      maxMessageLength = 2048,
      maxFileBytes = 0,
      _enabled = false;

  /// Logger yang dipakai komponen aplikasi; default nonaktif sampai
  /// diaktifkan oleh bootstrap sehingga test tidak menulis ke disk.
  static KioskFileLogger shared = KioskFileLogger.disabled();

  final int retentionDays;
  final int maxMessageLength;
  final int maxFileBytes;
  final DateTime Function() _clock;
  final bool _enabled;
  Directory? _directory;
  String? _lastDateKey;
  String? _currentPath;
  int _currentBytes = 0;

  static const List<String> _sensitiveKeys = <String>[
    'password',
    'username',
    'authorization',
    'token',
    'secret',
    'photo',
    'credential',
    'apikey',
    'api_key',
  ];

  static final RegExp _inlineSensitive = RegExp(
    r'''(["']?(?:password|username|authorization|token|secret|photo_data|photo|credential|apikey|api_key)["']?\s*[:=]\s*)(?:"[^"]*"|'[^']*'|[^\s,&}]+)''',
    caseSensitive: false,
  );

  static final RegExp _dailyLogName = RegExp(
    r'^kiosk-(\d{4})-(\d{2})-(\d{2})\.log$',
  );

  /// Direktori log default per platform.
  ///
  /// Windows: `%LOCALAPPDATA%\AREA31 Kiosk\logs\`
  /// Linux: `~/.local/share/AREA31 Kiosk/logs/`
  static Directory defaultDirectory({
    bool? isWindows,
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final windows = isWindows ?? Platform.isWindows;
    if (windows) {
      final local = env['LOCALAPPDATA']?.trim();
      final base = (local != null && local.isNotEmpty)
          ? local
          : (env['USERPROFILE']?.trim().isNotEmpty ?? false)
          ? env['USERPROFILE']!.trim()
          : Directory.current.path;
      return Directory(p.join(base, 'AREA31 Kiosk', 'logs'));
    }
    final home = env['HOME']?.trim();
    final base = (home != null && home.isNotEmpty)
        ? home
        : Directory.current.path;
    return Directory(
      p.join(base, '.local', 'share', 'AREA31 Kiosk', 'logs'),
    );
  }

  Directory get directory => _directory ??= defaultDirectory();

  /// File log harian terbaru yang ada di direktori log, atau null bila belum ada.
  File? latestLogFile() {
    try {
      final dir = directory;
      if (!dir.existsSync()) {
        return null;
      }
      File? latest;
      DateTime? latestDate;
      for (final entity in dir.listSync()) {
        if (entity is! File) {
          continue;
        }
        final match = _dailyLogName.firstMatch(p.basename(entity.path));
        if (match == null) {
          continue;
        }
        final date = DateTime(
          int.parse(match.group(1)!),
          int.parse(match.group(2)!),
          int.parse(match.group(3)!),
        );
        if (latestDate == null || date.isAfter(latestDate)) {
          latestDate = date;
          latest = entity;
        }
      }
      return latest;
    } catch (_) {
      return null;
    }
  }

  File _fileFor(DateTime date) =>
      File(p.join(directory.path, 'kiosk-${_dateKey(date)}.log'));

  void info(String message, {Map<String, Object?>? data}) {
    log('INFO', message, data: data);
  }

  void warn(String message, {Map<String, Object?>? data}) {
    log('WARN', message, data: data);
  }

  void error(String message, {Map<String, Object?>? data}) {
    log('ERROR', message, data: data);
  }

  void log(String level, String message, {Map<String, Object?>? data}) {
    if (!_enabled) {
      return;
    }
    try {
      final now = _clock();
      final dateKey = _dateKey(now);
      if (_lastDateKey != dateKey) {
        _lastDateKey = dateKey;
        cleanupExpired(now: now);
      }

      var body = _redactText(message);
      if (data != null && data.isNotEmpty) {
        final encoded = jsonEncode(_redactValue(data));
        body = '$body $encoded';
      }
      body = _truncate(body);

      final line =
          '${_timestamp(now)} [${level.toUpperCase()}] $body';
      final target = directory;
      if (!target.existsSync()) {
        target.createSync(recursive: true);
      }
      final file = _fileFor(now);
      if (_currentPath != file.path) {
        _currentPath = file.path;
        _currentBytes = file.existsSync() ? file.lengthSync() : 0;
      }
      if (_currentBytes >= maxFileBytes) {
        return;
      }
      final encoded = utf8.encode('$line\n');
      file.writeAsBytesSync(
        encoded,
        mode: FileMode.append,
        flush: false,
      );
      _currentBytes += encoded.length;
    } catch (_) {
      // Logging tidak boleh mengganggu alur kiosk.
    }
  }

  /// Menghapus file log harian yang lebih tua dari [retentionDays].
  void cleanupExpired({DateTime? now}) {
    if (!_enabled) {
      return;
    }
    try {
      final dir = directory;
      if (!dir.existsSync()) {
        return;
      }
      final today = _dayOnly(now ?? _clock());
      final cutoff = today.subtract(Duration(days: retentionDays));
      for (final entity in dir.listSync()) {
        if (entity is! File) {
          continue;
        }
        final match = _dailyLogName.firstMatch(p.basename(entity.path));
        if (match == null) {
          continue;
        }
        final date = DateTime(
          int.parse(match.group(1)!),
          int.parse(match.group(2)!),
          int.parse(match.group(3)!),
        );
        if (date.isBefore(cutoff)) {
          entity.deleteSync();
        }
      }
    } catch (_) {
      // Pembersihan gagal tidak boleh menghentikan aplikasi.
    }
  }

  Object? _redactValue(Object? value) {
    if (value is Map) {
      return value.map((key, item) {
        final name = key.toString();
        if (_isSensitive(name)) {
          return MapEntry(key, '[REDACTED]');
        }
        return MapEntry(key, _redactValue(item));
      });
    }
    if (value is List) {
      return value.map(_redactValue).toList();
    }
    if (value is String) {
      return _truncate(value);
    }
    return value;
  }

  String _redactText(String input) {
    var text = input;
    final trimmed = text.trimLeft();
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map || decoded is List) {
          return jsonEncode(_redactValue(decoded));
        }
      } catch (_) {
        // Bukan JSON valid: lanjutkan dengan redaksi pola teks.
      }
    }
    text = text.replaceAllMapped(
      _inlineSensitive,
      (match) => '${match.group(1)}[REDACTED]',
    );
    return text;
  }

  bool _isSensitive(String key) {
    final lower = key.toLowerCase();
    return _sensitiveKeys.any(lower.contains);
  }

  String _truncate(String text) {
    if (text.length <= maxMessageLength) {
      return text;
    }
    return '${text.substring(0, maxMessageLength)} [TRUNCATED]';
  }

  static DateTime _dayOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String _timestamp(DateTime date) {
    return '${_dateKey(date)} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}:'
        '${date.second.toString().padLeft(2, '0')}.'
        '${date.millisecond.toString().padLeft(3, '0')}';
  }
}
