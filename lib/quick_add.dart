/// Быстрый захват одной строкой: «Завтра 10:00 Позвонить !высокий #логистика 30мин /МИКРОН».
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';

class QuickAddResult {
  final String title;
  final DateTime? due;
  final int? estimate;
  final int priority;
  final List<String> tags;
  final String? project;
  const QuickAddResult(this.title, this.due, this.estimate, this.priority, this.tags, this.project);

  Json toTask(String projectId) => {
        'id': uuid.v4(),
        'title': title.isEmpty ? 'Без названия' : title,
        'notes': '',
        'projectId': projectId,
        'priority': priority,
        'done': false,
        'due': due?.toUtc().toIso8601String(),
        'reminder': null,
        'repeat': 'none',
        'checklist': <Json>[],
        'estimate': estimate ?? 60,
        'tags': tags,
        'timeline': true,
      };
}

QuickAddResult parseQuickAdd(String input, {DateTime? now}) {
  final n = now ?? DateTime.now();
  var s = ' ${input.trim()} ';
  final tags = <String>[];
  s = s.replaceAllMapped(RegExp(r'#([\wа-яё-]+)', caseSensitive: false), (m) {
    tags.add(m[1]!.toLowerCase());
    return ' ';
  });
  var priority = 1;
  s = s.replaceAllMapped(RegExp(r'!(высокий|high|2|1|0|низкий|low)', caseSensitive: false), (m) {
    final v = m[1]!.toLowerCase();
    priority = (v == 'высокий' || v == 'high' || v == '2') ? 2 : (v == 'низкий' || v == 'low' || v == '0') ? 0 : 1;
    return ' ';
  });
  int? estimate;
  s = s.replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)\s*(минут|мин|часов|час|ч|дней|день|д)(?![а-яё])', caseSensitive: false), (m) {
    final v = double.parse(m[1]!.replaceAll(',', '.'));
    final u = m[2]!.toLowerCase();
    estimate = u.startsWith('мин') ? v.round() : u.startsWith('ч') ? (v * 60).round() : (v * 480).round();
    return ' ';
  });
  String? project;
  s = s.replaceAllMapped(RegExp(r'/([\wа-яё -]+?)(?=\s|$)', caseSensitive: false), (m) {
    project = m[1]!.trim();
    return ' ';
  });
  DateTime? due;
  for (final e in {'сегодня': 0, 'завтра': 1, 'послезавтра': 2}.entries) {
    final re = RegExp('(?<![\\wа-яё])${e.key}(?![\\wа-яё])', caseSensitive: false);
    if (re.hasMatch(s)) {
      due = DateTime(n.year, n.month, n.day + e.value);
      s = s.replaceAll(re, ' ');
      break;
    }
  }
  if (due == null) {
    final dm = RegExp(r'\b(\d{1,2})\.(\d{1,2})(?:\.(\d{4}))?\b').firstMatch(s);
    if (dm != null) {
      due = DateTime(dm[3] != null ? int.parse(dm[3]!) : n.year, int.parse(dm[2]!), int.parse(dm[1]!));
      s = s.replaceRange(dm.start, dm.end, ' ');
    }
  }
  int? hh, mm;
  final tm = RegExp(r'\b(\d{1,2}):(\d{2})\b').firstMatch(s);
  if (tm != null) {
    hh = int.parse(tm[1]!);
    mm = int.parse(tm[2]!);
    s = s.replaceRange(tm.start, tm.end, ' ');
  }
  if (hh != null && mm != null) {
    due = due == null
        ? DateTime(n.year, n.month, n.day, hh, mm)
        : DateTime(due.year, due.month, due.day, hh, mm);
  }
  return QuickAddResult(s.replaceAll(RegExp(r'\s+'), ' ').trim(), due, estimate, priority, tags, project);
}

class QuickAddDialog extends StatefulWidget {
  final AppController controller;
  const QuickAddDialog({super.key, required this.controller});
  @override
  State<QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends State<QuickAddDialog> {
  final ctl = TextEditingController();
  String pid = '';
  @override
  void initState() {
    super.initState();
    final ps = widget.controller.data.visible('project');
    pid = ps.isEmpty ? '' : ps.first['id'] as String;
  }
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final r = parseQuickAdd(ctl.text);
    final projects = widget.controller.data.visible('project');
    if (r.project != null) {
      final hit = projects.where((p) => (p['name'] as String).toLowerCase().contains(r.project!.toLowerCase())).toList();
      if (hit.isNotEmpty) pid = hit.first['id'] as String;
    }
    return AlertDialog(
      title: const Text('Быстрая задача'),
      content: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'Завтра 10:00 Позвонить !высокий #логистика 30мин /МИКРОН'), onChanged: (_) => setState(() {})),
        const SizedBox(height: 8),
        Text('Распознано: ${r.title.isEmpty ? '—' : r.title} · срок ${r.due ?? '—'} · оценка ${r.estimate ?? 60} мин · приоритет ${r.priority} · ${r.tags.join(', ')}', style: Theme.of(context).textTheme.bodySmall),
        DropdownButtonFormField<String>(
          initialValue: pid,
          decoration: const InputDecoration(labelText: 'Проект'),
          items: projects.map((p) => DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String))).toList(),
          onChanged: (v) => setState(() => pid = v!),
        ),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(
          onPressed: pid.isEmpty ? null : () async {
            await widget.controller.save('task', r.toTask(pid));
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Создать'),
        ),
      ],
    );
  }
}