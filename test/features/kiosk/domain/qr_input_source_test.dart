import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/features/kiosk/domain/qr_input_source.dart';

void main() {
  test('SerialQrDecoder merangkai byte sampai CR/LF', () {
    final decoder = SerialQrDecoder();
    expect(decoder.add('ABC'.codeUnits), isEmpty);
    expect(decoder.add(<int>[13]), <String>['ABC']);
    expect(decoder.add('X\nY\r\n'.codeUnits), <String>['X', 'Y']);
  });
}
