import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/quick_add.dart';

void main() {
  test('quick add NLP', () {
    final now = DateTime(2026, 12, 2, 9);
    final r = parseQuickAdd('Завтра 10:00 Позвонить !высокий #логистика 30мин /МИКРОН', now: now);
    expect(r.title, 'Позвонить');
    expect(r.due, DateTime(2026, 12, 3, 10, 0));
    expect(r.priority, 2);
    expect(r.tags, ['логистика']);
    expect(r.estimate, 30);
    expect(r.project, 'МИКРОН');
    expect(parseQuickAdd('Отчет 2ч 05.12', now: now).estimate, 120);
    expect(parseQuickAdd('Отчет 2ч 05.12', now: now).due, DateTime(2026, 12, 5));
    expect(parseQuickAdd('Просто задача', now: now).title, 'Просто задача');
  });
}