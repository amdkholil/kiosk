import 'dart:async';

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

class SerialQrInputSource implements QrInputSource {
  SerialQrInputSource({required this.portName, required this.baudRate});

  final String portName;
  final int baudRate;

  final StreamController<String> _controller =
      StreamController<String>.broadcast();

  @override
  Stream<String> get codes => _controller.stream;

  @override
  Future<void> start() async {
    throw UnsupportedError(
      'Mode serial belum tersedia; gunakan scanner mode HID atau tambahkan plugin serial.',
    );
  }

  @override
  Future<void> stop() async {}

  void emit(String code) {
    if (code.trim().isNotEmpty) {
      _controller.add(code.trim());
    }
  }

  Future<void> dispose() => _controller.close();
}
