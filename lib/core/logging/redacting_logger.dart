import 'dart:convert';

class RedactingLogger {
  RedactingLogger({void Function(String line)? sink, this.maxLines = 200})
      : _sink = sink ?? ((_) {});

  final void Function(String line) _sink;
  final int maxLines;
  final List<String> lines = <String>[];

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

  void info(String message, {Map<String, Object?>? data}) {
    _log('INFO', message, data);
  }

  void warn(String message, {Map<String, Object?>? data}) {
    _log('WARN', message, data);
  }

  void error(String message, {Map<String, Object?>? data}) {
    _log('ERROR', message, data);
  }

  void _log(String level, String message, Map<String, Object?>? data) {
    final buffer = StringBuffer('$level $message');
    if (data != null && data.isNotEmpty) {
      buffer
        ..write(' ')
        ..write(jsonEncode(_redactMap(data)));
    }
    final line = buffer.toString();
    lines.add(line);
    if (lines.length > maxLines) {
      lines.removeRange(0, lines.length - maxLines);
    }
    _sink(line);
  }

  Map<String, Object?> _redactMap(Map<String, Object?> data) {
    return data.map(
      (key, value) => MapEntry(key, _redactValue(key, value)),
    );
  }

  Object? _redactValue(String key, Object? value) {
    final lowerKey = key.toLowerCase();
    if (_sensitiveKeys.any(lowerKey.contains)) {
      return '[REDACTED]';
    }
    if (value is Map) {
      return _redactMap(
        value.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    if (value is List) {
      return value.map((item) => _redactValue(key, item)).toList();
    }
    if (value is String && value.length > 256) {
      return '[REDACTED-LONG]';
    }
    return value;
  }
}
