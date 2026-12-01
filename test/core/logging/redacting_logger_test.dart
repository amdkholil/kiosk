import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/logging/redacting_logger.dart';

void main() {
  group('RedactingLogger', () {
    test('meredaksi kredensial dan foto', () {
      final logger = RedactingLogger();

      logger.info(
        'checkin',
        data: <String, Object?>{
          'nomor_visit': 'V-001',
          'password': 'super-secret',
          'authorization': 'Basic abc',
          'photo': 'base64-data',
          'decision': 'pass',
        },
      );

      final line = logger.lines.single;
      expect(line, contains('V-001'));
      expect(line, contains('pass'));
      expect(line, isNot(contains('super-secret')));
      expect(line, isNot(contains('base64-data')));
      expect(line, isNot(contains('Basic abc')));
      expect(line, contains('[REDACTED]'));
    });

    test('meredaksi string yang sangat panjang', () {
      final logger = RedactingLogger();

      logger.warn(
        'payload',
        data: <String, Object?>{'note': 'x' * 300},
      );

      expect(logger.lines.single, contains('[REDACTED-LONG]'));
    });

    test('meneruskan line ke sink', () {
      final received = <String>[];
      final logger = RedactingLogger(sink: received.add);

      logger.error('gagal', data: <String, Object?>{'code': 500});

      expect(received, hasLength(1));
      expect(received.single, contains('ERROR gagal'));
      expect(received.single, contains('500'));
    });
  });
}
