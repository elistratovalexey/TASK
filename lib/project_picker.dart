/// Сворачиваемое дерево проектов: у каждого родителя, включая верхний уровень,
/// есть переключатель раскрытия. При каждом открытии дерево свёрнуто до
/// верхнего уровня. Используется в поле «Проект» и в карточке задачи.
library;

import 'package:flutter/material.dart';
import 'domain.dart';

class ProjectPicker extends StatelessWidget {
  final ProjectTree tree;
  final String selected;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final bool allowAll;
  final String emptyLabel;
  final String? helperText;
  final Set<String> exclude;

  const ProjectPicker({
    super.key,
    required this.tree,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.allowAll = false,
    this.emptyLabel = '— выберите проект —',
    this.helperText,
    this.exclude = const {},
  });

  bool get hasSelection =>
      selected.isNotEmpty && tree.byId.containsKey(selected);

  String get label {
    if (hasSelection) return tree.path(selected);
    return allowAll ? 'Все проекты' : emptyLabel;
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? () => _open(context) : null,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Проект',
            border: const OutlineInputBorder(),
            helperText: helperText,
          ),
          isEmpty: !hasSelection && !allowAll,
          child: Row(children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasSelection || allowAll
                      ? Theme.of(context).textTheme.bodyLarge?.color
                      : Theme.of(context).hintColor,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ]),
        ),
      );

  void _open(BuildContext context) {
    // Состояние раскрытия живёт только внутри диалога:
    // каждое открытие — всё свёрнуто до верхнего уровня.
    final expanded = <String>{};
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final rows = <Widget>[];
          void walk(String id, int depth) {
            if (exclude.contains(id)) return;
            final p = tree.byId[id]!;
            final kids = (tree.children[id] ?? const <Json>[])
                .where((k) => !exclude.contains(k['id']))
                .toList();
            final open = expanded.contains(id);
            rows.add(Row(children: [
              SizedBox(width: 16.0 * depth),
              if (kids.isNotEmpty)
                IconButton(
                  tooltip: open ? 'Свернуть' : 'Развернуть',
                  icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
                  onPressed: () => setState(() {
                    if (open) {
                      expanded.remove(id);
                    } else {
                      expanded.add(id);
                    }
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
            if (open) {
              for (final k in kids) {
                walk(k['id'] as String, depth + 1);
              }
            }
          }

          if (allowAll) {
            rows.add(InkWell(
              onTap: () {
                onChanged('');
                Navigator.pop(ctx);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  const SizedBox(width: 48),
                  const Expanded(
                    child: Text('Все проекты',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  if (selected.isEmpty) const Icon(Icons.check, size: 18),
                ]),
              ),
            ));
          }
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