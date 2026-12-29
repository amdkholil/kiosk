abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

class FixedClock implements Clock {
  FixedClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;

  void advance(Duration duration) {
    value = value.add(duration);
  }
}

class TimeSyncService {
  TimeSyncService({Clock? baseClock}) : _baseClock = baseClock ?? SystemClock();

  final Clock _baseClock;
  Duration _offset = Duration.zero;

  Duration get offset => _offset;

  DateTime now() => _baseClock.now().add(_offset);

  void synchronizeToServerTime(
    DateTime serverTime, {
    Duration roundTrip = Duration.zero,
  }) {
    final serverAtReceive = serverTime.add(
      Duration(microseconds: roundTrip.inMicroseconds ~/ 2),
    );
    _offset = serverAtReceive.difference(_baseClock.now());
  }

  void reset() {
    _offset = Duration.zero;
  }
}

class TimestampFormatter {
  const TimestampFormatter();

  /// Format timestamp untuk field `checkin_at`/`checkout_at` di CRM.
  ///
  /// Meniru `str(datetime.now())` pada kiosk Python lama (`T001`): waktu
  /// lokal mesin tanpa zona, dipisah spasi, `yyyy-MM-dd HH:mm:ss[.ffffff]`
  /// (bagian pecahan dihilangkan bila nol), sehingga server menerima format
  /// yang sama persis dengan versi sebelumnya.
  String toLocalNaive(DateTime value) {
    final local = value.toLocal();
    final head =
        '${_pad(local.year, 4)}-${_pad(local.month, 2)}-${_pad(local.day, 2)} '
        '${_pad(local.hour, 2)}:${_pad(local.minute, 2)}:'
        '${_pad(local.second, 2)}';
    if (local.millisecond == 0 && local.microsecond == 0) {
      return head;
    }
    final micros = local.millisecond * 1000 + local.microsecond;
    return '$head.${_pad(micros, 6)}';
  }

  String _pad(int value, int width) => value.toString().padLeft(width, '0');
}
