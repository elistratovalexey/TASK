/// Экспорт CSV и ICS (календарь) без новых зависимостей.
library;

String _csvCell(dynamic v) {
  final s = v?.toString() ?? '';
  return (s.contains(',') || s.contains('"') || s.contains('\n'))
      ? '"${s.replaceAll('"', '""')}"' : s;
}

String tasksToCsv(List<Map<String, dynamic>> tasks) {
  final b = StringBuffer('id,title,project,due,reminder,done,estimate\n');
  for (final t in tasks) {
    b.writeln([t['id'], t['title'], t['projectId'], t['due'], t['reminder'], t['done'] == true ? '1' : '0', t['estimate']]
        .map(_csvCell).join(','));
  }
  return b.toString();
}

String _icsDate(DateTime d) {
  final u = d.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
}

String _icsText(dynamic v) => (v?.toString() ?? '')
    .replaceAll('\\', '\\\\').replaceAll(';', '\\;').replaceAll(',', '\\,').replaceAll('\n', '\\n');

String tasksToIcs(List<Map<String, dynamic>> tasks) {
  final b = StringBuffer('BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//ProjectReminders//RU\r\n');
  for (final t in tasks) {
    if (t['due'] == null) continue;
    final due = DateTime.tryParse(t['due'].toString());
    if (due == null) continue;
    b.writeln('BEGIN:VEVENT');
    b.writeln('UID:${_icsText(t['id'])}@projectreminders');
    b.writeln('DTSTAMP:${_icsDate(DateTime.now())}');
    b.writeln('DTSTART:${_icsDate(due)}');
    b.writeln('SUMMARY:${_icsText(t['title'])}');
    if (t['notes'] != null) b.writeln('DESCRIPTION:${_icsText(t['notes'])}');
    if (t['reminder'] != null) {
      final r = DateTime.tryParse(t['reminder'].toString());
      if (r != null) {
        b.writeln('BEGIN:VALARM');
        b.writeln('ACTION:DISPLAY');
        b.writeln('TRIGGER;VALUE=DATE-TIME:${_icsDate(r)}');
        b.writeln('DESCRIPTION:${_icsText(t['title'])}');
        b.writeln('END:VALARM');
      }
    }
    b.writeln('END:VEVENT');
  }
  b.writeln('END:VCALENDAR');
  return b.toString();
}