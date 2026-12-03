/// Stream generator that emits a countdown tick every second.
///
/// Uses wall-clock time to calculate remaining seconds so that the countdown
/// is accurate even when the device screen sleeps and [Stream.periodic] ticks
/// are throttled or dropped by the OS.
class TimerTicker {
  const TimerTicker();

  Stream<int> tick({required int ticks}) {
    if (ticks <= 0) return const Stream.empty();
    final startedAt = DateTime.now();
    return Stream.periodic(
      const Duration(seconds: 1),
      (_) {
        final elapsed = DateTime.now().difference(startedAt).inSeconds;
        final remaining = ticks - elapsed;
        return remaining < 0 ? 0 : remaining;
      },
    ).take(ticks);
  }
}

