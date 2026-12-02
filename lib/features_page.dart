/// Страница «Новое в 1.4»: все новые возможности поверх живого контроллера.
library;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'controller.dart';
import 'controller_p1.dart';
import 'controller_p4.dart';
import 'domain.dart';
import 'planner.dart';
import 'search.dart';
import 'search_store.dart';
import 'week_timeline.dart';
import 'pdf_export.dart';
import 'shopping_extra.dart';
import 'shopping_ui_extra.dart';
import 'knowledge_extra.dart';
import 'knowledge_ui_extra.dart';
import 'onboarding.dart';
import 'ui_common.dart';

class FeaturesPage extends StatefulWidget {
  final AppController controller;
  const FeaturesPage({super.key, required this.controller});
  @override
  State<FeaturesPage> createState() => _FeaturesPageState();
}

class _FeaturesPageState extends State<FeaturesPage> {
  AppController get c => widget.controller;
  bool bulk = false;
  bool week = false;
  final Set<String> sel = {};
  String noteId = '';
  String listId = '';
  String query = '';
  SearchFilters filters = const SearchFilters();

  List<Json> get tasks => c.data.visible('task');
  List<Json> get notes => c.data.visible('note');
  List<Json> get lists => c.data.visible('purchase_list');

  void snack(String msg, {VoidCallback? undo}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      action: undo == null ? null : SnackBarAction(label: 'Отменить', onPressed: undo),
    ));
  }

  Future<void> bulkComplete() async {
    for (final id in sel.toList()) {
      final t = tasks.where((x) => x['id'] == id).toList();
      if (t.isNotEmpty) await c.complete(t.first);
    }
    setState(sel.clear);
    snack('Отмечено выполненных: ${sel.length}');
  }

  Future<void> bulkDelete() async {
    final removed = tasks.where((t) => sel.contains(t['id'])).toList();
    for (final t in removed) {
      await c.save('task', t, deleted: true);
    }
    setState(sel.clear);
    snack('Удалено: ${removed.length}', undo: () async {
      for (final t in removed) {
        await c.save('task', t, deleted: false);
      }
    });
  }

  Future<void> reschedule(Json task, DateTime day) async {
    final old = task['due'] == null ? null : DateTime.parse(task['due']).toLocal();
    final newDue = DateTime(day.year, day.month, day.day, old?.hour ?? 9, old?.minute ?? 0);
    await c.save('task', moveDue(task, newDue, reason: 'Неделя: перенос перетаскиванием'));
    snack('Срок перенесён на ${day.day}.${day.month}');
  }

  Future<void> exportPdf() async {
    final bytes = await tasksPdf(tasks);
    await Printing.sharePdf(bytes: bytes, filename: 'tasks.pdf');
  }

  Future<void> importList(Map<String, dynamic> p) async {
    final shopId = await c.addShop((p['shop'] as String?) ?? 'Магазин');
    if (shopId == null) return;
    await c.save('purchase_list', {
      'id': uuid.v4(),
      'date': p['date'] ?? DateTime.now().toIso8601String().substring(0, 10),
      'shopId': shopId,
      'items': [
        for (final i in (p['items'] as List? ?? []))
          {'id': uuid.v4(), 'text': i['text'], 'qty': i['qty'] ?? '', 'done': false, if (i['price'] != null) 'price': i['price']},
      ],
    });
    snack('Список принят');
  }

  Future<void> onBarcode(String code) async {
    final prod = c.productByBarcode(code);
    if (prod != null) {
      snack('Найден товар: ${prod['name']}');
    } else {
      await c.save('product', {'id': uuid.v4(), 'name': 'Товар $code', 'barcode': code});
      snack('Товар добавлен со штрихкодом');
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = notes.where((n) => n['id'] == noteId).toList();
    final list = lists.where((l) => l['id'] == listId).toList();
    final saved = SavedSearchStore(c.prefs);
    return Scaffold(
      appBar: AppBar(title: const Text('Новое в 1.4')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // ---------- Вид и язык ----------
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Оформление и язык', style: Theme.of(context).textTheme.titleMedium),
          Slider(
            value: (c.prefs.getDouble('font_scale') ?? 1.0).clamp(0.8, 1.6),
            min: 0.8, max: 1.6, divisions: 16,
            label: 'Масштаб шрифта',
            onChanged: (v) async { await c.prefs.setDouble('font_scale', v); setState(() {}); },
          ),
          DropdownButtonFormField<String>(
            initialValue: c.prefs.getString('theme') ?? 'system',
            decoration: const InputDecoration(labelText: 'Тема'),
            items: const [
              DropdownMenuItem(value: 'system', child: Text('Как в системе')),
              DropdownMenuItem(value: 'light', child: Text('Светлая')),
              DropdownMenuItem(value: 'dark', child: Text('Тёмная')),
            ],
            onChanged: (v) async { await c.prefs.setString('theme', v!); setState(() {}); },
          ),
          DropdownButtonFormField<String>(
            initialValue: c.prefs.getString('color') ?? 'Индиго',
            decoration: const InputDecoration(labelText: 'Акцент'),
            items: colors.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
            onChanged: (v) async { await c.prefs.setString('color', v!); setState(() {}); },
          ),
          DropdownButtonFormField<String>(
            initialValue: c.prefs.getString('locale') ?? 'ru',
            decoration: const InputDecoration(labelText: 'Язык / Language'),
            items: const [
              DropdownMenuItem(value: 'ru', child: Text('Русский')),
              DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (v) async { await c.prefs.setString('locale', v!); setState(() {}); },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.slideshow),
            label: const Text('Показать онбординг'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OnboardingPage(prefs: c.prefs))),
          ),
        ]))),
        // ---------- Задачи ----------
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Задачи: неделя, поиск, мультивыбор, PDF', style: Theme.of(context).textTheme.titleMedium),
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Поиск'),
            onChanged: (v) => setState(() => query = v),
          ),
          Row(children: [
            Expanded(child: DropdownButtonFormField<String>(
              initialValue: '',
              decoration: const InputDecoration(labelText: 'Сохранённые поиски'),
              items: [const DropdownMenuItem(value: '', child: Text('— выбрать —')),
                ...saved.all().map((s) => DropdownMenuItem(value: s['name'] as String, child: Text(s['name'] as String)))],
              onChanged: (v) {
                if (v == null || v.isEmpty) return;
                final s = saved.all().firstWhere((e) => e['name'] == v);
                setState(() { query = s['query'] as String; filters = SearchFilters.fromJson((s['filters'] as Map?)?.cast<String, dynamic>() ?? {}); });
              },
            )),
            IconButton(
              tooltip: 'Сохранить поиск',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: () async {
                final name = query.trim().isEmpty ? 'Поиск ${saved.all().length + 1}' : query.trim();
                await saved.add(name, query, filters);
                setState(() {});
                snack('Поиск сохранён');
              },
            ),
          ]),
          Wrap(spacing: 8, children: [
            FilterChip(label: const Text('Неделя'), selected: week, onSelected: (v) => setState(() => week = v)),
            FilterChip(label: const Text('Мультивыбор'), selected: bulk, onSelected: (v) => setState(() { bulk = v; sel.clear(); })),
            if (bulk) ...[
              ActionChip(label: const Text('✓ Выполнить'), onPressed: bulkComplete),
              ActionChip(label: const Text('🗑 Удалить'), onPressed: bulkDelete),
            ],
            ActionChip(label: const Text('PDF'), onPressed: exportPdf),
            ActionChip(label: const Text('🔔 Тест напоминания'), onPressed: () async {
              await c.reminders.test();
              snack('Тест через 30 с. На Android будут кнопки «Выполнить/Отложить».');
            }),
          ]),
          if (week)
            SizedBox(
              height: 320,
              child: WeekTimeline(
                weekStart: DateTime.now().subtract(Duration(days: (DateTime.now().weekday - 1))),
                tasks: tasks,
                onReschedule: reschedule,
                onOpen: (t) => snack('Задача: ${t['title']}'),
              ),
            )
          else
            ...SearchIndex.build(tasks).query(query, filters: filters).take(30).map((t) => CheckboxListTile(
                  value: bulk ? sel.contains(t['id']) : t['done'] == true,
                  onChanged: (v) async {
                    if (bulk) { setState(() { v! ? sel.add(t['id']) : sel.remove(t['id']); }); }
                    else { await c.complete(t); setState(() {}); }
                  },
                  title: Text(t['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${t['due'] ?? '—'} · ${projPathLabel(t)}'),
                )),
        ]))),
        // ---------- База знаний ----------
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('База знаний: теги, ссылки, Markdown', style: Theme.of(context).textTheme.titleMedium),
          DropdownButtonFormField<String>(
            initialValue: noteId,
            decoration: const InputDecoration(labelText: 'Запись'),
            items: [const DropdownMenuItem(value: '', child: Text('— выбрать —')),
              ...notes.map((n) => DropdownMenuItem(value: n['id'] as String, child: Text(n['title'] as String)))],
            onChanged: (v) => setState(() => noteId = v ?? ''),
          ),
          if (note.isNotEmpty) ...[
            TagsField(
              tags: normalizeTags(note.first['tags']),
              onChanged: (t) async { await c.setNoteTags(note.first, t); setState(() {}); },
            ),
            const SizedBox(height: 8),
            Text('Ссылки на записи:', style: Theme.of(context).textTheme.labelMedium),
            Wrap(spacing: 6, children: [
              for (final n in notes.where((n) => n['id'] != noteId))
                FilterChip(
                  label: Text(n['title'] as String),
                  selected: ((note.first['links'] as List?) ?? []).contains(n['id']),
                  onSelected: (v) async {
                    final links = [for (final x in ((note.first['links'] as List?) ?? [])) x as String];
                    v ? links.add(n['id']) : links.remove(n['id']);
                    await c.setNoteLinks(note.first, links);
                    setState(() {});
                  },
                ),
            ]),
            BacklinksPanel(notes: notes, id: noteId, onOpen: (n) => setState(() => noteId = n['id'] as String)),
            MarkdownExportButton(markdown: c.noteMarkdown(note.first)),
          ],
        ]))),
        // ---------- Покупки ----------
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Покупки: бюджет, QR, импорт, штрихкод', style: Theme.of(context).textTheme.titleMedium),
          DropdownButtonFormField<String>(
            initialValue: listId,
            decoration: const InputDecoration(labelText: 'Список'),
            items: [const DropdownMenuItem(value: '', child: Text('— выбрать —')),
              ...lists.map((l) => DropdownMenuItem(value: l['id'] as String, child: Text('${l['date']} · ${shopLabel(l)}'))) ],
            onChanged: (v) => setState(() => listId = v ?? ''),
          ),
          if (list.isNotEmpty) ...[
            BudgetField(value: (list.first['budget'] as num?)?.toDouble(), onChanged: (v) async { await c.setListBudget(list.first, v); setState(() {}); }),
            Text('Итого: ${listTotal(list.first).toStringAsFixed(0)} · Остаток: ${(budgetLeft(list.first) ?? 0).toStringAsFixed(0)}'),
            Wrap(spacing: 8, children: [
              ActionChip(label: const Text('📤 Поделиться / QR'), onPressed: () => showDialog(context: context, builder: (_) => ShareListDialog(list: list.first, shopName: shopLabel(list.first)))),
              ActionChip(label: const Text('📥 Принять'), onPressed: () => showDialog(context: context, builder: (_) => ImportListDialog(onImport: importList))),
            ]),
          ],
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Сканировать штрихкод'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScanBarcodePage(onCode: onBarcode))),
          ),
        ]))),
        // ---------- Система ----------
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Text('Система', style: Theme.of(context).textTheme.titleMedium),
          SwitchListTile(
            title: const Text('Авто-перенос сроков по плану'),
            value: c.prefs.getBool('auto_apply_suggestions') ?? false,
            onChanged: (v) async { await c.prefs.setBool('auto_apply_suggestions', v); setState(() {}); },
          ),
          SwitchListTile(
            title: const Text('Сворачивать в трей (Windows)'),
            value: c.prefs.getBool('minimize_to_tray') ?? true,
            onChanged: (v) async { await c.prefs.setBool('minimize_to_tray', v); setState(() {}); },
          ),
          SwitchListTile(
            title: const Text('Запускать вместе с системой'),
            value: c.prefs.getBool('autostart') ?? false,
            onChanged: (v) async { await c.prefs.setBool('autostart', v); setState(() {}); },
          ),
        ]))),
      ]),
    );
  }

  String projPathLabel(Json t) {
    final tree = ProjectTree(c.data.visible('project'));
    return tree.byId.containsKey(t['projectId']) ? tree.path(t['projectId']) : '—';
  }

  String shopLabel(Json l) {
    final s = c.data.visible('shop').where((x) => x['id'] == l['shopId']).toList();
    return s.isEmpty ? '—' : s.first['name'] as String;
  }
}