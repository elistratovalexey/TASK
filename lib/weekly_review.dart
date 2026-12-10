/// Недельный обзор: выполнено, затрачено, помидоры, просрочено, по проектам.
library;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'controller.dart';
import 'domain.dart';
import 'planner.dart';
import 'habits.dart';

String weeklyReport(List<Json> tasks, List<Json> projects, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final from = n.subtract(const Duration(days: 7));
  final done = tasks.where((t) => t['done'] == true && t['finishedAt'] != null && DateTime.parse(t['finishedAt']).isAfter(from)).toList();
  final overdue = tasks.where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).isBefore(n)).toList();
  final spent = done.fold<int>(0, (s, t) => s + (spentTime(t)?.inMinutes ?? 0));
  final pomo = tasks.fold<int>(0, (s, t) => s + ((t['pomodoros'] as int?) ?? 0));
  final b = StringBuffer('# Недельный обзор (${from.day}.${from.month}–${n.day}.${n.month})\n\n');
  b.writeln('- Выполнено: ${done.length}');
  b.writeln('- Затрачено: ${(spent / 60).toStringAsFixed(1)} ч');
  b.writeln('- Помидоров: $pomo');
  b.writeln('- Просрочено сейчас: ${overdue.length}');
  b.writeln('\n## По проектам');
  for (final p in projects) {
    final cnt = done.where((t) => t['projectId'] == p['id']).length;
    if (cnt > 0) b.writeln('- ${p['name']}: $cnt');
  }
  b.writeln('\n## Привычки');
  for (final h in habits(tasks)) {
    b.writeln('- ${h['title']}: стрик ${streak([for (final x in (h['habitLog'] as List? ?? [])) x as String], now: n)} дн.');
  }
  return b.toString();
}

class WeeklyReviewPage extends StatelessWidget {
  final AppController controller;
  const WeeklyReviewPage({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final md = weeklyReport(controller.data.visible('task'), controller.data.visible('project'));
    return Scaffold(
      appBar: AppBar(title: const Text('Недельный обзор'), actions: [
        IconButton(tooltip: 'Поделиться / Markdown', icon: const Icon(Icons.share), onPressed: () => Share.share(md)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SelectableText(md, style: Theme.of(context).textTheme.bodyMedium),
      ]),
    );
  }
}