import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/search.dart';
import 'package:project_reminders/recurrence.dart';
import 'package:project_reminders/export_extra.dart';
import 'package:project_reminders/merge.dart';

void main() {
  test('search: tokens + filters + saved roundtrip', () {
    final recs = [
      {'id': '1', 'kind': 'task', 'title': 'Проверить горелку', 'people': [{'name': 'Иванов И. И.'}], 'done': false},
      {'id': '2', 'kind': 'task', 'title': 'Купить молоко', 'done': true},
    ];
    final idx = SearchIndex.build(recs);
    expect(idx.query('горелку').single['id'], '1');
    expect(idx.query('', filters: const SearchFilters(done: true)).single['id'], '2');
    expect(idx.query('', filters: const SearchFilters(person: 'иванов')).single['id'], '1');
    final f = const SearchFilters(kind: 'task', done: false);
    expect(SearchFilters.fromJson(f.toJson()).kind, 'task');
  });

  test('recurrence: skip to future + month clamp', () {
    final now = DateTime(2026, 11, 29, 12);
    expect(nextFutureOccurrence(DateTime(2026, 11, 20, 10), 'daily', now).isAfter(now), true);
    expect(addMonthsClamped(DateTime(2026, 1, 31), 1).day, 28);
    expect(nextFutureOccurrence(DateTime(2026, 1, 31), 'monthly', now).isAfter(now), true);
  });

  test('export: csv escaping + ics structure', () {
    final t = [{'id': 'x', 'title': 'A, "B"', 'due': '2026-11-30T09:00:00Z', 'reminder': '2026-11-30T08:00:00Z'}];
    expect(tasksToCsv(t), contains('"A, ""B"""'));
    final ics = tasksToIcs(t);
    expect(ics, contains('BEGIN:VEVENT'));
    expect(ics, contains('UID:x@projectreminders'));
    expect(ics, contains('BEGIN:VALARM'));
  });

  test('merge: disjoint ok, same-field conflict null', () {
    final base = {'title': 'T', 'notes': 'N', 'done': false};
    final a = {...base, 'notes': 'A'};
    final b = {...base, 'done': true};
    expect(autoMerge(base, a, b)!['notes'], 'A');
    expect(autoMerge(base, a, b)!['done'], true);
    expect(autoMerge(base, {...base, 'notes': 'A'}, {...base, 'notes': 'B'}), null);
  });
}