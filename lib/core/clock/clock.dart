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

  String toUtcIso8601(DateTime value) => value.toUtc().toIso8601String();
}
