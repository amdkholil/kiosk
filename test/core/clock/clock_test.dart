import 'package:flutter_test/flutter_test.dart';
import 'package:rebuild_flutter/core/clock/clock.dart';

void main() {
  group('TimeSyncService', () {
    test('menerapkan offset dari waktu server', () {
      final clock = FixedClock(DateTime.utc(2026, 1, 1, 10, 0, 0));
      final sync = TimeSyncService(baseClock: clock);

      sync.synchronizeToServerTime(
        DateTime.utc(2026, 1, 1, 10, 5, 0),
      );

      expect(
        sync.now().toUtc(),
        DateTime.utc(2026, 1, 1, 10, 5, 0),
      );
      expect(sync.offset, const Duration(minutes: 5));
    });

    test('memperhitungkan setengah round trip', () {
      final clock = FixedClock(DateTime.utc(2026, 1, 1, 10, 0, 0));
      final sync = TimeSyncService(baseClock: clock);

      sync.synchronizeToServerTime(
        DateTime.utc(2026, 1, 1, 10, 0, 10),
        roundTrip: const Duration(seconds: 2),
      );

      expect(
        sync.now().toUtc(),
        DateTime.utc(2026, 1, 1, 10, 0, 11),
      );
    });

    test('reset menghapus offset', () {
      final clock = FixedClock(DateTime.utc(2026, 1, 1, 10, 0, 0));
      final sync = TimeSyncService(baseClock: clock);

      sync.synchronizeToServerTime(DateTime.utc(2026, 1, 1, 12, 0, 0));
      sync.reset();

      expect(sync.now().toUtc(), DateTime.utc(2026, 1, 1, 10, 0, 0));
    });
  });

  test('TimestampFormatter meniru str(datetime.now()) versi Python lama', () {
    const formatter = TimestampFormatter();

    expect(
      formatter.toLocalNaive(DateTime(2026, 1, 1, 10, 0, 0)),
      '2026-01-01 10:00:00',
    );
    expect(
      formatter.toLocalNaive(DateTime(2026, 1, 1, 10, 0, 0, 123, 456)),
      '2026-01-01 10:00:00.123456',
    );
    expect(
      formatter.toLocalNaive(DateTime(2026, 1, 1, 10, 0, 0, 123)),
      '2026-01-01 10:00:00.123000',
    );
  });

  test('TimestampFormatter tidak pernah menyertakan zona (Z/offset)', () {
    const formatter = TimestampFormatter();
    final value = formatter.toLocalNaive(DateTime.utc(2026, 1, 1, 10, 0, 0));

    expect(value, isNot(contains('Z')));
    expect(value, isNot(contains('+')));
    expect(
      value,
      matches(RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}(\.\d{1,6})?$')),
    );
  });
}
