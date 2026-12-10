/// Двусторонний календарь: экспорт .ics, публикация в облако, импорт из облака.
library;

import 'dart:convert';
import 'controller.dart';
import 'domain.dart';
import 'ics.dart';

String _icsDate(DateTime d) {
  final u = d.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
}

String _esc(String s) => s.replaceAll('\\', '\\\\').replaceAll(',', '\\,').replaceAll(';', '\\;').replaceAll('\n', '\\n');

String exportIcs(List<Json> tasks, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final b = StringBuffer('BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//MoiProekty//1.5//RU\r\nCALSCALE:GREGORIAN\r\nX-WR-CALNAME:Мои проекты\r\n');
  for (final t in tasks) {
    if (t['due'] == null) continue;
    final start = DateTime.parse(t['due']);
    final end = start.add(Duration(minutes: (t['estimate'] as int?) ?? 60));
    b.write('BEGIN:VEVENT\r\n');
    b.write('UID:task-${t['id']}@moiproekty\r\n');
    b.write('DTSTAMP:${_icsDate(n)}\r\n');
    b.write('DTSTART:${_icsDate(start)}\r\n');
    b.write('DTEND:${_icsDate(end)}\r\n');
    b.write('SUMMARY:${_esc(t['title'] as String)}\r\n');
    if ((t['notes'] as String?)?.isNotEmpty == true) b.write('DESCRIPTION:${_esc(t['notes'] as String)}\r\n');
    if ((t['tags'] as List?)?.isNotEmpty == true) b.write('CATEGORIES:${(t['tags'] as List).map((e) => _esc(e.toString())).join(',')}\r\n');
    b.write('STATUS:${t['done'] == true ? 'CONFIRMED' : 'CONFIRMED'}\r\n');
    b.write('END:VEVENT\r\n');
  }
  b.write('END:VCALENDAR\r\n');
  return b.toString();
}

class CalendarSync {
  final AppController controller;
  CalendarSync(this.controller);

  Future<void> publish() async {
    final store = await controller.openStore();
    try {
      await store.writeText('calendar_ics.json', jsonEncode({'ics': exportIcs(controller.data.visible('task'))}));
    } finally {
      store.close();
    }
  }

  Future<int> importFromCloud() async {
    final store = await controller.openStore();
    String? raw;
    try {
      raw = await store.readText('calendar_ics.json');
    } finally {
      store.close();
    }
    if (raw == null) return 0;
    final events = parseIcs((jsonDecode(raw) as Map)['ics'] as String);
    final projects = controller.data.visible('project');
    if (projects.isEmpty) return 0;
    var created = 0;
    for (final e in events) {
      final uid = 'ics:${e['uid'] ?? ''}';
      final exists = controller.data.visible('task').any((t) => t['source'] == uid);
      if (exists) continue;
      await controller.save('task', icsToTask(e, projects.first['id'] as String));
      created++;
    }
    return created;
  }
}
/// ICS одного события задачи (для CalDAV PUT).
String eventIcs(Json t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final start = DateTime.parse(t['due']);
  final end = start.add(Duration(minutes: (t['estimate'] as int?) ?? 60));
  return 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//MoiProekty//1.5//RU\r\n'
      'BEGIN:VEVENT\r\nUID:task-${t['id']}@moiproekty\r\nDTSTAMP:${_icsDate(n)}\r\n'
      'DTSTART:${_icsDate(start)}\r\nDTEND:${_icsDate(end)}\r\n'
      'SUMMARY:${_esc(t['title'] as String)}\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n';
}
