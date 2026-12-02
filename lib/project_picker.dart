/// Сворачиваемое дерево проектов: при открытии всё свёрнуто до верхнего уровня.
library;

import 'package:flutter/material.dart';
import 'domain.dart';

class ProjectPicker extends StatelessWidget {
  final ProjectTree tree;
  final String selected;
  final ValueChanged<String> onChanged;
  final bool enabled;
  const ProjectPicker({
    super.key,
    required this.tree,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  String get label => selected.isEmpty || !tree.byId.containsKey(selected)
      ? 'Все проекты'
      : tree.path(selected);

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? () => _open(context) : null,
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Проект',
            border: OutlineInputBorder(),
          ),
          child: Row(children: [
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down),
          ]),
        ),
      );

  void _open(BuildContext context) {
    // Состояние раскрытия живёт только внутри диалога:
    // каждое открытие — свёрнуто до верхнего уровня.
    final expanded = <String>{};
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final rows = <Widget>[];
          void walk(String id, int depth) {
            final p = tree.byId[id]!;
            final kids = tree.children[id] ?? const <Json>[];
            rows.add(Row(children: [
              SizedBox(width: 16.0 * depth),
              if (kids.isNotEmpty)
                IconButton(
                  tooltip: expanded.contains(id) ? 'Свернуть' : 'Развернуть',
                  icon: Icon(expanded.contains(id)
                      ? Icons.expand_more
                      : Icons.chevron_right),
                  onPressed: () => setState(() {
                    expanded.contains(id)
                        ? expanded.remove(id)
                        : expanded.add(id);
                  }),
                )
              else
                const SizedBox(width: 48),
              Expanded(
                child: InkWell(
                  onTap: () {
                    onChanged(id);
                    Navigator.pop(ctx);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      p['name'] as String,
                      style: TextStyle(
                        fontWeight:
                            depth == 0 ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
              if (selected == id) const Icon(Icons.check, size: 18),
            ]));
            if (expanded.contains(id)) {
              for (final k in kids) {
                walk(k['id'] as String, depth + 1);
              }
            }
          }

          rows.add(InkWell(
            onTap: () {
              onChanged('');
              Navigator.pop(ctx);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('Все проекты',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ));
          for (final r in tree.roots) {
            walk(r['id'] as String, 0);
          }
          return AlertDialog(
            title: const Text('Проект'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: rows),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Закрыть'),
              ),
            ],
          );
        },
      ),
    );
  }
}