/// Оболочка «почтового» интерфейса: рельса, сайдбар, панель чтения.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'people.dart';
import 'search_store.dart';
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
  final String project;
  final String filter;
  final ValueChanged<String> onProject;
  final ValueChanged<String> onFilter;
  final String personId;
  final ValueChanged<String> onPerson;
  final VoidCallback onCreateProject;
  final ValueChanged<String> onProjectMenu;
  const ProjectsSidebar({super.key, required this.c, required this.project, required this.filter, required this.onProject, required this.onFilter, required this.personId, required this.onPerson, required this.onCreateProject, required this.onProjectMenu});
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
  }
  @override
  Widget build(BuildContext context) {
    final tree = ProjectTree(c.data.visible('project'));
    final tasks = c.data.visible('task');
    final smart = [
      ('all', Icons.inbox_outlined, 'Все задачи', tasks.where((t) => t['done'] != true).length),
      ('today', Icons.today_outlined, 'Сегодня', tasks.where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).toLocal().day == DateTime.now().day).length),
      ('overdue', Icons.warning_amber_outlined, 'Просроченные', tasks.where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).isBefore(DateTime.now())).length),
      ('star', Icons.star_outline, 'Важные', tasks.where((t) => t['priority'] == 2 && t['done'] != true).length),
      ('done', Icons.check_circle_outline, 'Выполненные', tasks.where((t) => t['done'] == true).length),
    ];
    Widget treeLevel(String? parent, int depth) {
      return Column(children: [
        for (final p in tree.children[parent] ?? const <Json>[])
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
                    : IconButton(
                        iconSize: 18,
                        icon: Icon(expand.contains(id) ? Icons.expand_more : Icons.chevron_right),
                        onPressed: () => setState(() => expand.contains(id) ? expand.remove(id) : expand.add(id)),
                      ),
                title: Text(p['name'] as String, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('${tasks.where((t) => t['projectId'] == id && t['done'] != true).length}', style: Theme.of(context).textTheme.bodySmall),
                  IconButton(iconSize: 18, tooltip: 'Действия с проектом', onPressed: () => widget.onProjectMenu(id), icon: const Icon(Icons.more_vert)),
                ]),
                onTap: () => widget.onProject(id),
              ),
              if (expand.contains(id)) treeLevel(id, depth + 1),
            ]);
          }),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(8), children: [
      ListTile(
        leading: CircleAvatar(child: Text('Е', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary))),
        title: const Text('Мои проекты', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: const Text('elistratov.alexey', style: TextStyle(fontSize: 11)),
      ),
      const Divider(),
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
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: OutlinedButton.icon(onPressed: widget.onCreateProject, icon: const Icon(Icons.create_new_folder_outlined), label: const Text('Создать проект')),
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
          selected: widget.filter == k && widget.project.isEmpty,
          leading: Icon(ic, size: 20),
          title: Text(lb, style: const TextStyle(fontSize: 13)),
          trailing: Text('$ct', style: Theme.of(context).textTheme.bodySmall),
          onTap: () => widget.onFilter(k),
        ),
      const Divider(),
      Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('ПРОЕКТЫ', style: Theme.of(context).textTheme.labelSmall)),
      treeLevel(null, 0),
      const Divider(),
      Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Text('СОХРАНЁННЫЕ ВИДЫ', style: Theme.of(context).textTheme.labelSmall)),
      for (final s in SavedSearchStore(c.prefs).all())
        ListTile(
          dense: true,
          leading: const Icon(Icons.bookmark_outline, size: 18),
          title: Text(s['name'] as String, style: const TextStyle(fontSize: 13)),
          onTap: () => widget.onFilter(s['filter'] as String? ?? 'all'),
        ),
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
            OutlinedButton.icon(
              onPressed: () async { await c.save('task', task, deleted: true); onClose(); },
              icon: const Icon(Icons.delete_outline), label: const Text('Удалить'),
            ),
          ]),
          const SizedBox(height: 16),
          Text('Срок и оценка', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
            child: Text('Срок: ${task['due'] ?? '—'}\nОценка: ${task['estimate'] ?? 60} мин', style: const TextStyle(fontSize: 13, height: 1.5)),
          ),
          if (ck.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Чек-лист', style: Theme.of(context).textTheme.labelSmall),
            for (final item in ck)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: item['done'] == true,
                title: Text(item['text'] as String, style: const TextStyle(fontSize: 13)),
                onChanged: (v) {
                  final u = clone(task);
                  for (final x in u['checklist']) { if (x['id'] == item['id']) x['done'] = v; }
                  c.save('task', u);
                },
              ),
          ],
          if ((task['notes'] as String? ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Заметки', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
              child: Text(task['notes'] as String, style: const TextStyle(fontSize: 13, height: 1.6)),
            ),
          ],
        ])),
      ]),
    );
  }
}
