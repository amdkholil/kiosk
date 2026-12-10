import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';

abstract class QrInputSource {
  Stream<String> get codes;

  Future<void> start();

  Future<void> stop();
}

class FakeQrInputSource implements QrInputSource {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  bool _started = false;

  @override
  Stream<String> get codes => _controller.stream;

  @override
  Future<void> start() async {
    _started = true;
  }

  @override
  Future<void> stop() async {
    _started = false;
  }

  void emit(String code) {
    if (_started && code.trim().isNotEmpty) {
      _controller.add(code.trim());
    }
  }

  Future<void> dispose() => _controller.close();
}

class HidKeyboardQrInputSource implements QrInputSource {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  final StringBuffer _buffer = StringBuffer();
  bool _started = false;

  @override
  Stream<String> get codes => _controller.stream;

  @override
  Future<void> start() async {
    _started = true;
  }

  @override
  Future<void> stop() async {
    _started = false;
    _buffer.clear();
  }

  void onKey(String key) {
    if (!_started) {
      return;
    }
    if (key == '\n' || key == '\r') {
      final code = _buffer.toString().trim();
      _buffer.clear();
      if (code.isNotEmpty) {
        _controller.add(code);
      }
      return;
    }
    if (key.length == 1) {
      _buffer.write(key);
    }
  }

  Future<void> dispose() => _controller.close();
}

/// Decoder byte serial menjadi kode QR per baris (CR/LF).
/// Hanya byte ASCII printable (32-126) yang dipakai; byte lain diabaikan,
/// jadi QR non-ASCII tidak didukung dan buffer dibuang saat [clear].
class SerialQrDecoder {
  final StringBuffer _buffer = StringBuffer();

  List<String> add(List<int> bytes) {
    final codes = <String>[];
    for (final byte in bytes) {
      if (byte == 10 || byte == 13) {
        final code = _buffer.toString().trim();
        _buffer.clear();
        if (code.isNotEmpty) {
          codes.add(code);
        }
        continue;
      }
      if (byte >= 32 && byte <= 126) {
        _buffer.writeCharCode(byte);
      }
    }
    return codes;
  }

  void clear() => _buffer.clear();
}

class SerialQrInputSource implements QrInputSource {
  SerialQrInputSource({required this.portName, required this.baudRate});

  final String portName;
  final int baudRate;

  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  final SerialQrDecoder _decoder = SerialQrDecoder();

  SerialPort? _port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _subscription;

  @override
  Stream<String> get codes => _controller.stream;

  /// True bila port serial sedang terbuka.
  bool get isOpen => _port != null;

  @override
  Future<void> start() async {
    if (_port != null) {
      return;
    }
    final port = SerialPort(portName);
    if (!port.open(mode: SerialPortMode.readWrite)) {
      port.dispose();
      throw StateError('Gagal membuka scanner serial $portName');
    }

    final config = port.config;
    config
      ..baudRate = baudRate
      ..bits = 8
      ..parity = SerialPortParity.none
      ..stopBits = 1;
    config.setFlowControl(SerialPortFlowControl.none);
    port.config = config;

    final reader = SerialPortReader(port, timeout: 100);
    _port = port;
    _reader = reader;
    _subscription = reader.stream.listen(
      (bytes) {
        for (final code in _decoder.add(bytes)) {
          _controller.add(code);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        // Port dapat terputus; input HID/manual tetap tersedia.
      },
    );
  }

  @override
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _reader?.close();
    _reader = null;
    _decoder.clear();
    final port = _port;
    _port = null;
    if (port != null) {
      port.close();
      port.dispose();
    }
  }

  void emit(String code) {
    if (code.trim().isNotEmpty) {
      _controller.add(code.trim());
    }
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}
