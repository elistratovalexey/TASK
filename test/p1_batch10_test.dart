import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/calendar_sync.dart';
import 'package:project_reminders/ics.dart';

void main() {
  test('ics export roundtrip', () {
    final tasks = [
      {'id': 'a', 'title': 'Встреча, важно', 'notes': 'строка1\nстрока2', 'due': '2026-12-03T10:00:00.000Z', 'estimate': 60, 'tags': ['работа']},
      {'id': 'b', 'title': 'Без срока'},
    ];
    final ics = exportIcs(tasks, now: DateTime(2026, 12, 2));
    expect(ics, contains('BEGIN:VEVENT'));
    expect(ics, contains('UID:task-a@moiproekty'));
    expect(ics, contains('SUMMARY:Встреча\\, важно'));
    expect(ics, contains('CATEGORIES:работа'));
    final back = parseIcs(ics);
    expect(back.length, 1);
    expect(back.first['summary'], 'Встреча, важно');
  });
}