/// Обзор дня: MIT (до 3), план на сегодня, перенос просроченных, «жду ответа».
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'planner.dart';
import 'task_status.dart';

class TodayReviewPage extends StatefulWidget {
  final AppController controller;
  const TodayReviewPage({super.key, required this.controller});
  @override
  State<TodayReviewPage> createState() => _TodayReviewPageState();
}

class _TodayReviewPageState extends State<TodayReviewPage> {
  AppController get c => widget.controller;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final plan = c.plan();
    final slots = plan.byDay[today] ?? const <Slot>[];
    final tasks = c.data.visible('task');
    final mit = mitTasks(tasks);
    final overdue = overdueTasks(tasks, now: now);
    final waiting = waitingTasks(tasks);
    return Scaffold(
      appBar: AppBar(title: const Text('Обзор дня')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Главные задачи дня (MIT, до 3)', style: Theme.of(context).textTheme.titleMedium),
        ...tasks.where((t) => t['done'] != true).take(40).map((t) => CheckboxListTile(
              value: t['mit'] == true,
              onChanged: mit.length >= 3 && t['mit'] != true
                  ? null
                  : (v) async { await c.save('task', toggleMit(t, v == true)); setState(() {}); },
              title: Text(t['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('Срок: ${t['due'] ?? '—'}'),
            )),
        const Divider(),
        Text('План на сегодня', style: Theme.of(context).textTheme.titleMedium),
        if (slots.isEmpty) const Text('На сегодня ничего не запланировано.'),
        ...slots.map((s) => ListTile(
              dense: true,
              leading: Text('${hm(s.from.hour * 60 + s.from.minute)}'),
              title: Text(s.task['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Text('${s.minutes} мин'),
            )),
        if (plan.suggestions.isNotEmpty)
          Align(alignment: Alignment.centerLeft, child: FilledButton.tonal(
            onPressed: () async { await c.applySuggestions(plan.suggestions); setState(() {}); },
            child: Text('Применить переносы (${plan.suggestions.length})'),
          )),
        const Divider(),
        Text('Просроченные (${overdue.length})', style: Theme.of(context).textTheme.titleMedium),
        ...overdue.map((t) => ListTile(
              title: Text(t['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('Срок: ${t['due']}'),
              trailing: Wrap(spacing: 6, children: [
                ActionChip(label: const Text('Сегодня'), onPressed: () async { await c.save('task', rollover(t, today)); setState(() {}); }),
                ActionChip(label: const Text('Завтра'), onPressed: () async { await c.save('task', rollover(t, today.add(const Duration(days: 1)))); setState(() {}); }),
              ]),
            )),
        const Divider(),
        Text('Жду ответа (${waiting.length})', style: Theme.of(context).textTheme.titleMedium),
        ...waiting.map((t) => ListTile(
              title: Text(t['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${t['waitingFor'] ?? '—'} · с ${t['waitingSince'] ?? '—'}'),
              trailing: ActionChip(label: const Text('В работу'), onPressed: () async { await c.save('task', applyStatus(t, 'active')); setState(() {}); }),
            )),
      ]),
    );
  }
}