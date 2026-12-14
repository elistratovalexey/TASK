/// Столбец справа от сайдбара: фильтр проектов сверху; средние столбцы
/// «Знания» и «Покупки», тап по записи раскрывает её в правом столбце.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'row_ui.dart';
import 'shopping.dart';
import 'shopping_model.dart';

class ProjectFilterBar extends StatelessWidget {
  final AppController c;
  final String project;
  final ValueChanged<String> onChanged;
  const ProjectFilterBar({super.key, required this.c, required this.project, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final tree = ProjectTree(c.data.visible('project'));
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: DropdownButtonFormField<String>(
        initialValue: tree.byId.containsKey(project) ? project : '',
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Проект',
          prefixIcon: Icon(Icons.folder_outlined),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem(value: '', child: Text('Все проекты')),
          for (final e in tree.flatten())
            DropdownMenuItem(
              value: e.project['id'] as String,
              child: Text(
                '${'   ' * e.depth}${e.project['name']}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (v) => onChanged(v ?? ''),
      ),
    );
  }
}

class NotesColumn extends StatefulWidget {
  final AppController c;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final void Function(Json)? onEdit;
  const NotesColumn({super.key, required this.c, required this.selectedId, required this.onSelect, this.onEdit});
  @override
  State<NotesColumn> createState() => _NotesColumnState();
}

class _NotesColumnState extends State<NotesColumn> {
  final expanded = <String>{};
  String query = '';
  Dataset? _td;
  ProjectTree? _tt;
  AppController get c => widget.c;
  @override
  void initState() {
    super.initState();
    expanded.addAll(ProjectTree(c.data.visible('note'), nameKey: 'title').roots.map((n) => n['id'] as String));
  }
  @override
  Widget build(BuildContext context) {
    final notes = c.data.visible('note');
    if (_td != c.data) {
      _td = c.data;
      _tt = ProjectTree(notes, nameKey: 'title');
    }
    final tree = _tt!;
    final q = query.trim().toLowerCase();
    final rows = <({Json note, int depth})>[];
    void walk(Json n, int depth) {
      final text = '${n['title']} ${n['text'] ?? ''}'.toLowerCase();
      final hit = q.isEmpty || text.contains(q);
      if (hit) rows.add((note: n, depth: depth));
      if (q.isNotEmpty || expanded.contains(n['id'])) {
        for (final ch in tree.children[n['id']] ?? const <Json>[]) {
          walk(ch, depth + 1);
        }
      }
    }
    for (final r in tree.roots) {
      walk(r, 0);
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Поиск по названию и тексту', isDense: true),
          onChanged: (v) => setState(() => query = v),
        ),
      ),
      if (q.isEmpty && notes.isNotEmpty)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() => expanded.isEmpty ? expanded.addAll(tree.children.keys) : expanded.clear()),
            child: Text(expanded.isEmpty ? 'Развернуть всё' : 'Свернуть всё'),
          ),
        ),
      Expanded(
        child: rows.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(notes.isEmpty ? 'Записей пока нет — нажмите «Запись» сверху.' : 'Ничего не найдено', textAlign: TextAlign.center)))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final n = rows[i].note;
                  final id = n['id'] as String;
                  final kids = tree.children[id]?.length ?? 0;
                  final files = (n['attachments'] as List? ?? const []).length;
                  final ck = (n['checklist'] as List?) ?? const [];
                  return ColorStripe(
                    colorKey: n['color'],
                    child: ListTile(
                      selected: widget.selectedId == id,
                      contentPadding: EdgeInsets.only(left: 8.0 + 16.0 * rows[i].depth.clamp(0, 8), right: 4),
                      leading: kids == 0
                          ? const SizedBox(width: 40, child: Icon(Icons.article_outlined))
                          : IconButton(
                              tooltip: expanded.contains(id) ? 'Свернуть' : 'Развернуть',
                              onPressed: () => setState(() => expanded.contains(id) ? expanded.remove(id) : expanded.add(id)),
                              icon: Icon(expanded.contains(id) || q.isNotEmpty ? Icons.expand_more : Icons.chevron_right),
                            ),
                      title: Text(n['title'] as String, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        [
                          if (kids > 0) 'Разделов: $kids',
                          if (files > 0) 'Файлов: $files',
                          if (ck.isNotEmpty) 'Чек-лист: ${ck.where((x) => x['done'] == true).length}/${ck.length}',
                          if ((n['text'] as String? ?? '').isNotEmpty) (n['text'] as String).split('\n').first,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => widget.onSelect(id),
                      trailing: widget.onEdit == null
                          ? null
                          : IconButton(tooltip: 'Изменить', onPressed: () => widget.onEdit!(n), icon: const Icon(Icons.edit_outlined)),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

class ListsColumn extends StatelessWidget {
  final AppController c;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final void Function(Json)? onEdit;
  const ListsColumn({super.key, required this.c, required this.selectedId, required this.onSelect, this.onEdit});
  @override
  Widget build(BuildContext context) {
    final lists = purchaseLists(c.data).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    final shops = shopsById(c.data);
    final byDate = <String, List<Json>>{};
    for (final l in lists) {
      byDate.putIfAbsent(l['date'] as String, () => []).add(l);
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Text('Почта: тема «СПИСОК ПОКУПОК», по покупке в строке', style: TextStyle(fontSize: 12)),
        ),
        if (lists.isEmpty)
          const Padding(padding: EdgeInsets.all(32), child: Text('Списков покупок пока нет. Нажмите «Список», выберите дату и магазин.', textAlign: TextAlign.center)),
        for (final d in dates) ...[
          ListTile(
            dense: true,
            title: Text(dateTitle(d), style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Магазинов: ${byDate[d]!.length}'),
          ),
          for (final l in byDate[d]!)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 0, 12, 8),
              child: ListTile(
                selected: selectedId == l['id'],
                leading: const Icon(Icons.storefront_outlined),
                title: Text(shops[l['shopId']]?['name'] ?? 'Магазин удалён'),
                subtitle: Text('Куплено ${(l['items'] as List).where((i) => i['done'] == true).length} из ${(l['items'] as List).length}'),
                onTap: () => onSelect(l['id'] as String),
                trailing: onEdit == null
                    ? null
                    : IconButton(tooltip: 'Изменить список', onPressed: () => onEdit!(l), icon: const Icon(Icons.edit_outlined)),
              ),
            ),
        ],
      ],
    );
  }
}
