/// Оболочка «почтового» интерфейса: рельса, сайдбар (все вкладки), панели чтения.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'people.dart';
import 'search_store.dart';
import 'shopping.dart';
import 'shopping_model.dart';
import 'ui_themes.dart';

class UiRail extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onThemes;
  const UiRail({super.key, required this.tab, required this.onTab, required this.onThemes});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 56,
      color: cs.surfaceContainer,
      child: Column(children: [
        const SizedBox(height: 10),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(10)),
          alignment: Alignment.center,
          child: Text('М', style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 12),
        IconButton(tooltip: 'Задачи', isSelected: tab == 0, onPressed: () => onTab(0), icon: const Icon(Icons.checklist_outlined)),
        IconButton(tooltip: 'База знаний', isSelected: tab == 1, onPressed: () => onTab(1), icon: const Icon(Icons.menu_book_outlined)),
        IconButton(tooltip: 'Покупки', isSelected: tab == 2, onPressed: () => onTab(2), icon: const Icon(Icons.shopping_cart_outlined)),
        const Spacer(),
        IconButton(tooltip: 'Темы и настройки', onPressed: onThemes, icon: const Icon(Icons.palette_outlined)),
        const SizedBox(height: 10),
      ]),
    );
  }
}

class ProjectsSidebar extends StatefulWidget {
  final AppController c;
  final int tab;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final String project;
  final String filter;
  final ValueChanged<String> onProject;
  final ValueChanged<String> onFilter;
  final String personId;
  final ValueChanged<String> onPerson;
  final VoidCallback onCreateProject;
  final ValueChanged<String> onProjectMenu;
  final void Function(String name, String query) onApplyView;
  final ValueChanged<String> onDeleteView;
  final ValueChanged<int> onTab;
  final VoidCallback onCreateRecord;
  const ProjectsSidebar({super.key, required this.c, required this.tab, required this.onTab, required this.onCreateRecord, required this.selectedId, required this.onSelect, required this.project, required this.filter, required this.onProject, required this.onFilter, required this.personId, required this.onPerson, required this.onCreateProject, required this.onProjectMenu, required this.onApplyView, required this.onDeleteView});
  @override
  State<ProjectsSidebar> createState() => _ProjectsSidebarState();
}

class _ProjectsSidebarState extends State<ProjectsSidebar> {
  final expand = <String>{};
  AppController get c => widget.c;
  @override
  void initState() {
    super.initState();
    expand.addAll(ProjectTree(c.data.visible('project')).roots.map((p) => p['id'] as String));
    expand.addAll(ProjectTree(c.data.visible('note'), nameKey: 'title').roots.map((p) => p['id'] as String));
  }
  @override
  Widget build(BuildContext context) {
    final tree = ProjectTree(c.data.visible('project'));
    final noteTree = ProjectTree(c.data.visible('note'), nameKey: 'title');
    final tasks = c.data.visible('task');
    final views = SavedSearchStore(c.prefs).all();
    final lists = purchaseLists(c.data).toList()..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    final shops = shopsById(c.data);
    final smart = [
      ('Все', Icons.inbox_outlined, 'Все задачи', tasks.where((t) => t['done'] != true).length),
      ('Сегодня', Icons.today_outlined, 'Сегодня', tasks.where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).toLocal().day == DateTime.now().day).length),
      ('Просроченные', Icons.warning_amber_outlined, 'Просроченные', tasks.where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).isBefore(DateTime.now())).length),
      ('Важные', Icons.star_outline, 'Важные', tasks.where((t) => t['priority'] == 2 && t['done'] != true).length),
      ('Выполненные', Icons.check_circle_outline, 'Выполненные', tasks.where((t) => t['done'] == true).length),
    ];
    Widget projLevel(List<Json> items, int depth) => Column(children: [
      for (final p in items)
        Builder(builder: (context) {
          final id = p['id'] as String;
          final kids = tree.children[id] ?? const <Json>[];
          return Column(children: [
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.only(left: 8.0 + depth * 14, right: 8),
              selected: widget.project == id,
              leading: kids.isEmpty
                  ? const Icon(Icons.folder_outlined, size: 18)
                  : IconButton(iconSize: 18, icon: Icon(expand.contains(id) ? Icons.expand_more : Icons.chevron_right), onPressed: () => setState(() => expand.contains(id) ? expand.remove(id) : expand.add(id))),
              title: Text(p['name'] as String, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('${tasks.where((t) => t['projectId'] == id && t['done'] != true).length}', style: Theme.of(context).textTheme.bodySmall),
                IconButton(iconSize: 18, tooltip: 'Действия с проектом', onPressed: () => widget.onProjectMenu(id), icon: const Icon(Icons.more_vert)),
              ]),
              onTap: () => widget.onProject(id),
            ),
            if (expand.contains(id)) projLevel(kids, depth + 1),
          ]);
        }),
    ]);
    Widget noteLevel(List<Json> items, int depth) => Column(children: [
      for (final n in items)
        Builder(builder: (context) {
          final id = n['id'] as String;
          final kids = noteTree.children[id] ?? const <Json>[];
          return Column(children: [
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.only(left: 8.0 + depth * 14, right: 8),
              selected: widget.selectedId == id,
              leading: kids.isEmpty
                  ? const Icon(Icons.article_outlined, size: 18)
                  : IconButton(iconSize: 18, icon: Icon(expand.contains(id) ? Icons.expand_more : Icons.chevron_right), onPressed: () => setState(() => expand.contains(id) ? expand.remove(id) : expand.add(id))),
              title: Text(n['title'] as String, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              subtitle: kids.isEmpty ? null : Text('Разделов: ${kids.length}', style: const TextStyle(fontSize: 11)),
              onTap: () => widget.onSelect(id),
            ),
            if (expand.contains(id)) noteLevel(kids, depth + 1),
          ]);
        }),
    ]);
    return ListView(padding: const EdgeInsets.all(8), children: [
      ListTile(
        leading: CircleAvatar(child: Text('Е', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary))),
        title: const Text('Мои проекты', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: const Text('elistratov.alexey', style: TextStyle(fontSize: 11)),
      ),
      const Divider(),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton(tooltip: 'Задачи', isSelected: widget.tab == 0, onPressed: () => widget.onTab(0), icon: const Icon(Icons.checklist_outlined)),
        IconButton(tooltip: 'База знаний', isSelected: widget.tab == 1, onPressed: () => widget.onTab(1), icon: const Icon(Icons.menu_book_outlined)),
        IconButton(tooltip: 'Покупки', isSelected: widget.tab == 2, onPressed: () => widget.onTab(2), icon: const Icon(Icons.shopping_cart_outlined)),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: OutlinedButton.icon(
          onPressed: widget.tab == 0 ? widget.onCreateProject : widget.onCreateRecord,
          icon: Icon(widget.tab == 0 ? Icons.create_new_folder_outlined : Icons.add),
          label: Text(widget.tab == 0 ? 'Создать проект' : widget.tab == 1 ? 'Новая запись' : 'Новый список'),
        ),
      ),
      if (widget.tab == 0) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: DropdownButtonFormField<String>(
            initialValue: peopleById(c.data).containsKey(widget.personId) ? widget.personId : '',
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Задействован', prefixIcon: Icon(Icons.person_outline), isDense: true),
            items: [
              const DropdownMenuItem(value: '', child: Text('Все люди')),
              for (final p in peopleList(c.data))
                DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => widget.onPerson(v ?? ''),
          ),
        ),
        ListTile(
          dense: true,
          selected: widget.project.isEmpty,
          leading: const Icon(Icons.apps, size: 20),
          title: const Text('Все проекты', style: TextStyle(fontSize: 13)),
          onTap: () => widget.onProject(''),
        ),
        const Divider(),
        for (final (k, ic, lb, ct) in smart)
          ListTile(
            dense: true,
            selected: widget.filter == k,
            leading: Icon(ic, size: 20),
            title: Text(lb, style: const TextStyle(fontSize: 13)),
            trailing: Text('$ct', style: Theme.of(context).textTheme.bodySmall),
            onTap: () => widget.onFilter(k),
          ),
        const Divider(),
        Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('ПРОЕКТЫ', style: Theme.of(context).textTheme.labelSmall)),
        if (tree.roots.isEmpty)
          const ListTile(dense: true, leading: Icon(Icons.folder_off_outlined, size: 18), title: Text('Проектов пока нет', style: TextStyle(fontSize: 12)), subtitle: Text('Создайте проект кнопкой выше — здесь появится дерево.', style: TextStyle(fontSize: 11)))
        else
          projLevel(tree.roots, 0),
        const Divider(),
        Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('СОХРАНЁННЫЕ ВИДЫ', style: Theme.of(context).textTheme.labelSmall)),
        if (views.isEmpty)
          const ListTile(dense: true, leading: Icon(Icons.bookmark_add_outlined, size: 18), title: Text('Нет сохранённых видов', style: TextStyle(fontSize: 12)), subtitle: Text('Сохраните текущий поиск и фильтры кнопкой в панели поиска — вид появится здесь.', style: TextStyle(fontSize: 11)))
        else
          for (final s in views)
            ListTile(
              dense: true,
              leading: const Icon(Icons.bookmark_outline, size: 18),
              title: Text(s['name'] as String, style: const TextStyle(fontSize: 13)),
              subtitle: Text((s['query'] as String? ?? '').isEmpty ? 'без запроса' : s['query'] as String, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(iconSize: 16, tooltip: 'Удалить вид', onPressed: () => widget.onDeleteView(s['name'] as String), icon: const Icon(Icons.close)),
              onTap: () => widget.onApplyView(s['name'] as String, s['query'] as String? ?? ''),
            ),
      ],
      if (widget.tab == 1) ...[
        ListTile(
          dense: true,
          selected: widget.selectedId.isEmpty,
          leading: const Icon(Icons.apps, size: 20),
          title: const Text('Все записи', style: TextStyle(fontSize: 13)),
          onTap: () => widget.onSelect(''),
        ),
        const Divider(),
        Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('ЗАПИСИ', style: Theme.of(context).textTheme.labelSmall)),
        if (noteTree.roots.isEmpty)
          const ListTile(dense: true, leading: Icon(Icons.note_add_outlined, size: 18), title: Text('Записей пока нет', style: TextStyle(fontSize: 12)), subtitle: Text('Нажмите «Запись» справа внизу, чтобы добавить первую.', style: TextStyle(fontSize: 11)))
        else
          noteLevel(noteTree.roots, 0),
      ],
      if (widget.tab == 2) ...[
        ListTile(
          dense: true,
          selected: widget.selectedId.isEmpty,
          leading: const Icon(Icons.apps, size: 20),
          title: const Text('Все списки', style: TextStyle(fontSize: 13)),
          onTap: () => widget.onSelect(''),
        ),
        const Divider(),
        Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('СПИСКИ ПОКУПОК', style: Theme.of(context).textTheme.labelSmall)),
        if (lists.isEmpty)
          const ListTile(dense: true, leading: Icon(Icons.playlist_add_outlined, size: 18), title: Text('Списков пока нет', style: TextStyle(fontSize: 12)), subtitle: Text('Нажмите «Список», выберите дату и магазин.', style: TextStyle(fontSize: 11)))
        else
          for (final l in lists)
            ListTile(
              dense: true,
              selected: widget.selectedId == l['id'],
              leading: const Icon(Icons.storefront_outlined, size: 18),
              title: Text(shops[l['shopId']]?['name'] ?? 'Магазин удалён', style: const TextStyle(fontSize: 13)),
              subtitle: Text(dateTitle(l['date'] as String), style: const TextStyle(fontSize: 11)),
              trailing: Text('${(l['items'] as List).where((i) => i['done'] == true).length}/${(l['items'] as List).length}', style: Theme.of(context).textTheme.bodySmall),
              onTap: () => widget.onSelect(l['id'] as String),
            ),
      ],
      const Divider(),
      Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('ТЕМА ИНТЕРФЕЙСА', style: Theme.of(context).textTheme.labelSmall)),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in uiThemes.entries)
          ChoiceChip(
            label: Text(e.value, style: const TextStyle(fontSize: 11)),
            selected: (c.prefs.getString('ui_theme') ?? 'graphite') == e.key,
            onSelected: (_) async {
              await c.prefs.setString('ui_theme', e.key);
              await c.load();
              setState(() {});
            },
          ),
      ]),
    ]);
  }
}

class TaskReadPane extends StatelessWidget {
  final AppController c;
  final Json task;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  const TaskReadPane({super.key, required this.c, required this.task, required this.onEdit, required this.onClose});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tree = ProjectTree(c.data.visible('project'));
    final ck = (task['checklist'] as List?) ?? const [];
    return Container(
      color: cs.surface,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
          child: Row(children: [
            Expanded(child: Text(task['title'] as String, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            IconButton(tooltip: 'Изменить', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
            IconButton(tooltip: 'Закрыть', onPressed: onClose, icon: const Icon(Icons.close)),
          ]),
        ),
        const Divider(height: 1),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            Chip(label: Text(tree.byId.containsKey(task['projectId']) ? tree.path(task['projectId']) : '—', style: const TextStyle(fontSize: 11))),
            Chip(label: Text(task['done'] == true ? 'Выполнена' : 'Активна', style: const TextStyle(fontSize: 11))),
            if (task['priority'] == 2) const Chip(label: Text('★ Важная', style: TextStyle(fontSize: 11))),
            for (final g in (task['tags'] as List? ?? const [])) Chip(label: Text('#$g', style: const TextStyle(fontSize: 11))),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            FilledButton.icon(onPressed: () => c.complete(task), icon: const Icon(Icons.check), label: Text(task['done'] == true ? 'Вернуть' : 'Выполнить')),
            OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), label: const Text('Изменить')),
            OutlinedButton.icon(onPressed: () async { await c.save('task', task, deleted: true); onClose(); }, icon: const Icon(Icons.delete_outline), label: const Text('Удалить')),
          ]),
          const SizedBox(height: 16),
          Text('Срок и оценка', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 6),
          Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)), child: Text('Срок: ${task['due'] ?? '—'}\nОценка: ${task['estimate'] ?? 60} мин', style: const TextStyle(fontSize: 13, height: 1.5))),
          if (ck.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Чек-лист', style: Theme.of(context).textTheme.labelSmall),
            for (final item in ck)
              CheckboxListTile(
                dense: true, contentPadding: EdgeInsets.zero,
                value: item['done'] == true,
                title: Text(item['text'] as String, style: const TextStyle(fontSize: 13)),
                onChanged: (v) { final u = clone(task); for (final x in u['checklist']) { if (x['id'] == item['id']) x['done'] = v; } c.save('task', u); },
              ),
          ],
          if ((task['notes'] as String? ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Заметки', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)), child: Text(task['notes'] as String, style: const TextStyle(fontSize: 13, height: 1.6))),
          ],
        ])),
      ]),
    );
  }
}

class NoteReadPane extends StatelessWidget {
  final AppController c;
  final Json note;
  final VoidCallback onClose;
  final VoidCallback? onEdit;
  const NoteReadPane({super.key, required this.c, required this.note, required this.onClose, this.onEdit});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ck = (note['checklist'] as List?) ?? const [];
    final files = (note['attachments'] as List?) ?? const [];
    return Container(
      color: cs.surface,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
          child: Row(children: [
            Expanded(child: Text(note['title'] as String, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            if (onEdit != null) IconButton(tooltip: 'Изменить', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
            IconButton(tooltip: 'Закрыть', onPressed: onClose, icon: const Icon(Icons.close)),
          ]),
        ),
        const Divider(height: 1),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final g in (note['tags'] as List? ?? const [])) Chip(label: Text('#$g', style: const TextStyle(fontSize: 11))),
            for (final p in involvedNames(c.data, note, short: true)) Chip(label: Text(p, style: const TextStyle(fontSize: 11))),
          ]),
          const SizedBox(height: 12),
          if ((note['text'] as String? ?? '').isNotEmpty)
            Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)), child: SelectableText(note['text'] as String, style: const TextStyle(fontSize: 13, height: 1.6))),
          if (ck.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Чек-лист', style: Theme.of(context).textTheme.labelSmall),
            for (final item in ck)
              CheckboxListTile(
                dense: true, contentPadding: EdgeInsets.zero,
                value: item['done'] == true,
                title: Text(item['text'] as String, style: const TextStyle(fontSize: 13)),
                onChanged: (v) { final u = clone(note); for (final x in u['checklist']) { if (x['id'] == item['id']) x['done'] = v; } c.save('note', u); },
              ),
          ],
          if (files.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Файлы', style: Theme.of(context).textTheme.labelSmall),
            for (final a in files)
              ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.attach_file, size: 18), title: Text(a['name'] as String, style: const TextStyle(fontSize: 13))),
          ],
        ])),
      ]),
    );
  }
}

class ListReadPane extends StatefulWidget {
  final AppController c;
  final Json list;
  final VoidCallback onClose;
  const ListReadPane({super.key, required this.c, required this.list, required this.onClose});
  @override
  State<ListReadPane> createState() => _ListReadPaneState();
}

class _ListReadPaneState extends State<ListReadPane> {
  final input = TextEditingController();
  AppController get c => widget.c;
  Json get list => widget.list;
  @override
  void dispose() { input.dispose(); super.dispose(); }
  Future<void> saveItems(List<Json> items) => c.save('purchase_list', {...list, 'items': items});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = (list['items'] as List).cast<Json>();
    final shops = shopsById(c.data);
    final total = items.fold<int>(0, (s, i) => s + ((i['price'] as num?)?.toInt() ?? 0));
    final budget = (list['budget'] as num?)?.toInt() ?? 0;
    return Container(
      color: cs.surface,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
          child: Row(children: [
            Expanded(child: Text('${shops[list['shopId']]?['name'] ?? 'Магазин'} · ${dateTitle(list['date'] as String)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            IconButton(tooltip: 'Закрыть', onPressed: widget.onClose, icon: const Icon(Icons.close)),
          ]),
        ),
        const Divider(height: 1),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)), child: Text('Куплено: ${items.where((i) => i['done'] == true).length} из ${items.length}\nСумма: $total ₽${budget > 0 ? ' · Бюджет: $budget ₽ · Остаток: ${budget - total} ₽' : ''}', style: const TextStyle(fontSize: 13, height: 1.5))),
          const SizedBox(height: 12),
          for (final i in items)
            CheckboxListTile(
              dense: true, contentPadding: EdgeInsets.zero,
              value: i['done'] == true,
              title: Text(itemLabel(i), style: TextStyle(fontSize: 13, decoration: i['done'] == true ? TextDecoration.lineThrough : null)),
              onChanged: (v) => saveItems([for (final x in items) x['id'] == i['id'] ? {...x, 'done': v} : x]),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: input, decoration: const InputDecoration(labelText: 'Новая покупка', isDense: true), onSubmitted: (_) => add())),
            IconButton(tooltip: 'Добавить', onPressed: add, icon: const Icon(Icons.add)),
          ]),
          if ((list['note'] as String? ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(list['note'] as String, style: const TextStyle(fontSize: 12, height: 1.5)),
          ],
        ])),
      ]),
    );
  }
  void add() {
    final t = input.text.trim();
    if (t.isEmpty) return;
    final items = [...(list['items'] as List).cast<Json>(), {'id': uuid.v4(), 'text': t, 'done': false}];
    input.clear();
    saveItems(items);
  }
}
