/// Привычки: ежедневные отметки и стрики.
library;

import 'domain.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

bool checkedOn(List<String> log, DateTime d) => log.contains(dayKey(d));

int streak(List<String> log, {DateTime? now}) {
  final n = now ?? DateTime.now();
  var day = DateTime(n.year, n.month, n.day);
  if (!checkedOn(log, day)) day = day.subtract(const Duration(days: 1));
  var s = 0;
  while (checkedOn(log, day)) {
    s++;
    day = day.subtract(const Duration(days: 1));
  }
  return s;
}

Json checkIn(Json habit, DateTime day) {
  final log = [for (final x in (habit['habitLog'] as List? ?? [])) x as String];
  final k = dayKey(day);
  if (!log.contains(k)) log.add(k);
  return {...clone(habit), 'habitLog': log};
}

List<Json> habits(List<Json> tasks) =>
    tasks.where((t) => t['habit'] == true).toList();