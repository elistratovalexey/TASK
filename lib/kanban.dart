/// Kanban-доска с перетаскиванием между колонками.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'task_status.dart';

class KanbanPage extends StatelessWidget {
  final AppController controller;
  final void Function(Json task) onOpen;
  const KanbanPage({super.key, required this.controller, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final tasks = controller.data.visible('task');
    return Scaffold(
      appBar: AppBar(title: const Text('Kanban')),
      body: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final col in kanbanColumns)
            SizedBox(
              width: 280,
              child: DragTarget<Json>(
                onAcceptWithDetails: (det) async {
                  final t = det.data;
                  if (statusOf(t) == col) return;
                  if (col == 'done') {
                    await controller.complete(t);
                  } else {
                    await controller.save('task', applyStatus(t, col));
                  }
                },
                builder: (ctx, cand, _) => Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cand.isNotEmpty
                        ? Theme.of(ctx).colorScheme.primaryContainer
                        : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${kanbanTitles[col]} (${tasks.where((t) => statusOf(t) == col).length})',
                        style: Theme.of(ctx).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    for (final t in tasks.where((t) => statusOf(t) == col))
                      Draggable<Json>(
                        data: t,
                        feedback: Material(child: Padding(padding: const EdgeInsets.all(8), child: Text(t['title'] as String))),
                        childWhenDragging: Opacity(opacity: .35, child: _card(ctx, t)),
                        child: _card(ctx, t),
                      ),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _card(BuildContext ctx, Json t) => Card(
        child: InkWell(
          onTap: () => onOpen(t),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t['title'] as String, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text('${t['due'] ?? '—'}${t['waiting'] == true ? ' · жду: ${t['waitingFor'] ?? ''}' : ''}',
                  style: Theme.of(ctx).textTheme.bodySmall),
            ]),
          ),
        ),
      );
}