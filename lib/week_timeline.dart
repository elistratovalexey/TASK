/// Недельная шкала с перетаскиванием блоков между днями.
library;

import 'package:flutter/material.dart';

class WeekTimeline extends StatelessWidget {
  final DateTime weekStart;
  final List<Map<String, dynamic>> tasks;
  final void Function(Map<String, dynamic> task, DateTime newDay) onReschedule;
  final void Function(Map<String, dynamic> task) onOpen;
  const WeekTimeline({super.key, required this.weekStart, required this.tasks, required this.onReschedule, required this.onOpen});

  List<Map<String, dynamic>> _forDay(DateTime d) => tasks.where((t) {
        if (t['due'] == null) return false;
        final due = DateTime.parse(t['due']).toLocal();
        return due.year == d.year && due.month == d.month && due.day == d.day;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final days = List.generate(7, (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i));
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final d in days)
        Expanded(
          child: DragTarget<Map<String, dynamic>>(
            onAcceptWithDetails: (det) => onReschedule(det.data, d),
            builder: (ctx, cand, _) => Container(
              margin: const EdgeInsets.all(2),
              padding: const EdgeInsets.all(4),
              color: cand.isNotEmpty ? Theme.of(ctx).colorScheme.primaryContainer : null,
              child: Column(children: [
                Text('${d.day}.${d.month}', style: Theme.of(ctx).textTheme.labelSmall),
                for (final t in _forDay(d))
                  LongPressDraggable<Map<String, dynamic>>(
                    data: t,
                    feedback: Material(child: Padding(padding: const EdgeInsets.all(6), child: Text(t['title'] as String))),
                    child: GestureDetector(
                      onTap: () => onOpen(t),
                      child: Card(child: Padding(padding: const EdgeInsets.all(4), child: Text(t['title'] as String, maxLines: 2, overflow: TextOverflow.ellipsis))),
                    ),
                  ),
              ]),
            ),
          ),
        ),
    ]);
  }
}