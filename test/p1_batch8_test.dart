import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/task_status.dart';

void main() {
  final base = {'id': 't', 'title': 'T', 'done': false};
  test('status transitions', () {
    expect(statusOf(base), 'backlog');
    final w = applyStatus(base, 'waiting', now: DateTime(2026, 12, 2));
    expect(statusOf(w), 'waiting');
    expect(w['waitingSince'], isNotNull);
    final a = applyStatus(w, 'active');
    expect(statusOf(a), 'active');
    expect(a['waiting'], false);
    expect(statusOf({...a, 'done': true}), 'done');
  });
  test('rollover keeps time', () {
    final t = {...base, 'due': '2026-12-01T10:30:00.000Z'};
    final r = rollover(t, DateTime(2026, 12, 5));
    expect(DateTime.parse(r['due']).toLocal().day, 5);
    expect(DateTime.parse(r['due']).toLocal().hour, DateTime.parse(t['due'] as String).toLocal().hour);
    expect((r['dueHistory'] as List).isNotEmpty, true);
  });
  test('mit / waiting / overdue', () {
    final m = toggleMit(base, true);
    expect(mitTasks([m]).length, 1);
    expect(waitingTasks([applyStatus(base, 'waiting')]).length, 1);
    expect(overdueTasks([{...base, 'due': '2026-12-01T00:00:00.000Z'}], now: DateTime(2026, 12, 2)).length, 1);
  });
}