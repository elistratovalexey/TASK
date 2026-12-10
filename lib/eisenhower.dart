/// Матрица Эйзенхауэра: срочное × важное, с перетаскиванием.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';

bool isUrgent(Json t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  if (t['due'] == null) return false;
  return DateTime.parse(t['due']).isBefore(n.add(const Duration(days: 2)));
}

bool isImportant(Json t) => t['priority'] == 2 || t['mit'] == true;

String quadrantOf(Json t, {DateTime? now}) =>
    '${isImportant(t) ? 'i' : 'n'}${isUrgent(t, now: now) ? 'u' : 'n'}';

Json applyQuadrant(Json t, String q, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final u = clone(t);
  final important = q.startsWith('i');
  final urgent = q.endsWith('u');
  u['priority'] = important ? 2 : 1;
  u['mit'] = important;
  if (urgent) {
    u['due'] = DateTime(n.year, n.month, n.day, 18).toUtc().toIso8601String();
  } else if (t['due'] != null) {
    u['due'] = DateTime(n.year, n.month, n.day + 7, 18).toUtc().toIso8601String();
  }
  return u;
}

class MatrixPage extends StatelessWidget {
  final AppController controller;
  final void Function(Json task) onOpen;
  const MatrixPage({super.key, required this.controller, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final tasks = controller.data.visible('task').where((t) => t['done'] != true).toList();
    const quads = [
      ('iu', 'Сделать сейчас', 'Важное · срочное'),
      ('in', 'Запланировать', 'Важное · не срочное'),
      ('nu', 'Делегировать', 'Не важное · срочное'),
      ('nn', 'Отложить', 'Не важное · не срочное'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Матрица Эйзенхауэра')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(8),
        children: [
          for (final q in quads)
            DragTarget<Json>(
              onAcceptWithDetails: (det) async {
                if (quadrantOf(det.data) == q.$1) return;
                await controller.save('task', applyQuadrant(det.data, q.$1));
              },
              builder: (ctx, cand, _) => Container(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cand.isNotEmpty
                      ? Theme.of(ctx).colorScheme.primaryContainer
                      : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(q.$2, style: Theme.of(ctx).textTheme.titleSmall),
                  Text(q.$3, style: Theme.of(ctx).textTheme.bodySmall),
                  Expanded(child: ListView(children: [
                    for (final t in tasks.where((t) => quadrantOf(t) == q.$1))
                      Draggable<Json>(
                        data: t,
                        feedback: Material(child: Padding(padding: const EdgeInsets.all(8), child: Text(t['title'] as String))),
                        child: Card(child: InkWell(
                          onTap: () => onOpen(t),
                          child: Padding(padding: const EdgeInsets.all(8), child: Text(t['title'] as String, maxLines: 2, overflow: TextOverflow.ellipsis)),
                        )),
                      ),
                  ])),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}