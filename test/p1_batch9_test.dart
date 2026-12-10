import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/habits.dart';
import 'package:project_reminders/eisenhower.dart';
import 'package:project_reminders/ics.dart';
import 'package:project_reminders/weekly_review.dart';

void main() {
  test('streak', () {
    final now = DateTime(2026, 12, 2);
    expect(streak(['2026-12-01', '2026-11-30', '2026-11-29'], now: now), 3);
    expect(streak(['2026-12-02', '2026-12-01'], now: now), 2);
    expect(streak([], now: now), 0);
    final h = checkIn({'id': 'h', 'title': 'H'}, now);
    expect((h['habitLog'] as List), ['2026-12-02']);
  });
  test('eisenhower', () {
    final now = DateTime(2026, 12, 2);
    final t = {'id': 't', 'title': 'T', 'priority': 2, 'due': '2026-12-03T10:00:00.000Z'};
    expect(quadrantOf(t, now: now), 'iu');
    final moved = applyQuadrant(t, 'nn', now: now);
    expect(moved['priority'], 1);
    expect(moved['mit'], false);
  });
  test('ics', () {
    const ics = 'BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Встреча\nDTSTART:20261203T100000Z\nDTEND:20261203T110000Z\nUID:u1\nEND:VEVENT\nEND:VCALENDAR';
    final e = parseIcs(ics);
    expect(e.length, 1);
    expect(e.first['summary'], 'Встреча');
    final t = icsToTask(e.first, 'p');
    expect(t['estimate'], 60);
    expect(t['source'], 'ics:u1');
  });
  test('weekly report', () {
    final now = DateTime(2026, 12, 2);
    final tasks = [
      {'id': 'a', 'title': 'A', 'done': true, 'finishedAt': '2026-12-01T10:00:00.000Z', 'startedAt': '2026-12-01T09:00:00.000Z', 'projectId': 'p'},
      {'id': 'b', 'title': 'B', 'done': false, 'due': '2026-12-01T00:00:00.000Z'},
    ];
    final md = weeklyReport(tasks, [{'id': 'p', 'name': 'P'}], now: now);
    expect(md, contains('Выполнено: 1'));
    expect(md, contains('Просрочено сейчас: 1'));
    expect(md, contains('- P: 1'));
  });
}