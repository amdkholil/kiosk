import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/qr_input_source.dart';

void main() {
  test('FakeQrInputSource hanya memancarkan setelah start', () async {
    final source = FakeQrInputSource();
    final received = <String>[];
    final subscription = source.codes.listen(received.add);

    source.emit('SEBELUM');
    await source.start();
    source.emit('V-001');
    await Future<void>.delayed(Duration.zero);

    expect(received, <String>['V-001']);
    await subscription.cancel();
    await source.dispose();
  });

  test('HidKeyboardQrInputSource merangkai karakter sampai Enter', () async {
    final source = HidKeyboardQrInputSource();
    final received = <String>[];
    final subscription = source.codes.listen(received.add);

    await source.start();
    for (final char in 'ABC123'.split('')) {
      source.onKey(char);
    }
    source.onKey('\r');
    source.onKey('\n');
    source.onKey('X');
    source.onKey('\n');
    await Future<void>.delayed(Duration.zero);

    expect(received, <String>['ABC123', 'X']);
    await subscription.cancel();
    await source.dispose();
  });

  test('HidKeyboardQrInputSource mengabaikan input sebelum start', () async {
    final source = HidKeyboardQrInputSource();
    final received = <String>[];
    final subscription = source.codes.listen(received.add);

    source.onKey('A');
    source.onKey('\n');
    await Future<void>.delayed(Duration.zero);

    expect(received, isEmpty);
    await subscription.cancel();
    await source.dispose();
  });

  test('SerialQrInputSource melaporkan belum tersedia', () async {
    final source = SerialQrInputSource(portName: 'COM7', baudRate: 9600);

    await expectLater(source.start(), throwsA(isA<UnsupportedError>()));
    await source.dispose();
  });
}
