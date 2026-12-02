/// Повторения: «перескочить к будущему» и плавающее время (чистая логика).
library;

DateTime addMonthsClamped(DateTime d, int months) {
  final y = d.year + ((d.month - 1 + months) ~/ 12);
  final m = ((d.month - 1 + months) % 12) + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d.day.clamp(1, lastDay), d.hour, d.minute, d.second);
}

/// Следующий экземпляр строго после [now]; просроченные не накапливаются.
DateTime nextFutureOccurrence(DateTime due, String repeat, DateTime now) {
  var d = due;
  var guard = 0;
  while (!d.isAfter(now) && guard++ < 100000) {
    switch (repeat) {
      case 'daily': d = d.add(const Duration(days: 1)); break;
      case 'weekly': d = d.add(const Duration(days: 7)); break;
      case 'monthly': d = addMonthsClamped(d, 1); break;
      default: return d;
    }
  }
  return d;
}

bool isFloating(Map<String, dynamic> task) => task['floating'] == true;
DateTime wallClockToUtc(DateTime wall, Duration offset) => wall.subtract(offset);
DateTime utcToWallClock(DateTime utc, Duration offset) => utc.add(offset);