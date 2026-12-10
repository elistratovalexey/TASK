/// Импорт календаря .ics: VEVENT → задачи.
library;

import 'domain.dart';

DateTime? _dt(String v) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})Z?)?$').firstMatch(v);
  if (m == null) return null;
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!),
      int.parse(m[4] ?? '0'), int.parse(m[5] ?? '0'));
}

List<Map<String, dynamic>> parseIcs(String text) {
  final events = <Map<String, dynamic>>[];
  Map<String, dynamic>? cur;
  for (var line in text.split(RegExp(r'\r?\n'))) {
    line = line.trim();
    if (line == 'BEGIN:VEVENT') { cur = {}; continue; }
    if (line == 'END:VEVENT') {
      if (cur != null && cur['summary'] != null) events.add(cur);
      cur = null;
      continue;
    }
    if (cur == null) continue;
    final i = line.indexOf(':');
    if (i < 0) continue;
    final key = line.substring(0, i).split(';').first.toUpperCase();
    final val = line.substring(i + 1).replaceAll('\\,', ',').replaceAll('\\;', ';').replaceAll('\\n', '\n').replaceAll('\\\\', '\\');
    switch (key) {
      case 'SUMMARY': cur['summary'] = val; break;
      case 'DESCRIPTION': cur['description'] = val; break;
      case 'UID': cur['uid'] = val; break;
      case 'DTSTART': cur['start'] = _dt(val); break;
      case 'DTEND': cur['end'] = _dt(val); break;
    }
  }
  return events;
}

Json icsToTask(Map e, String projectId) {
  final start = e['start'] as DateTime?;
  final end = e['end'] as DateTime?;
  final minutes = (start != null && end != null)
      ? end.difference(start).inMinutes.clamp(1, 480)
      : 60;
  return {
    'id': uuid.v4(),
    'title': e['summary'],
    'notes': e['description'] ?? '',
    'projectId': projectId,
    'priority': 1,
    'done': false,
    'due': start?.toUtc().toIso8601String(),
    'reminder': null,
    'repeat': 'none',
    'checklist': <Json>[],
    'estimate': minutes,
    'timeline': true,
    'source': 'ics:${e['uid'] ?? ''}',
  };
}