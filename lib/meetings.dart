import 'package:flutter/material.dart';

import 'attachments_ui.dart';
import 'controller.dart';
import 'domain.dart';
import 'people.dart';
import 'row_ui.dart';

String _two(int n) => n.toString().padLeft(2, '0');

String __dateLabel(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  final l = d.toLocal();
  return '${_two(l.day)}.${_two(l.month)}.${l.year}';
}

Future<bool> _confirm(BuildContext context, String title, String text, {String action = 'Продолжить'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    ) ??
    false;
String meetingDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
String meetingTime(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}';

/// Fourth tab: meeting cards with date, time range, topic and people.
class MeetingsView extends StatefulWidget {
  final AppController controller;
  const MeetingsView({super.key, required this.controller});
  @override
  State<MeetingsView> createState() => _MeetingsViewState();
}

class _MeetingsViewState extends State<MeetingsView> {
  AppController get c => widget.controller;

  Future<void> open([Json? old]) async {
    final res = await Navigator.of(context).push<Json>(
      MaterialPageRoute(builder: (_) => MeetingEditorPage(controller: c, old: old)),
    );
    if (res != null) await c.save('meeting', res);
  }

  Future<void> addFiles(Json m, Future<List<PickedFile>> Function() source) async {
    final picked = await source();
    final metas = <Json>[for (final a in (m['attachments'] as List? ?? const [])) clone(a)];
    for (final f in picked) {
      metas.add(await c.files.import(f.path, name: f.name, kind: f.kind));
    }
    await c.save('meeting', {...m, 'attachments': metas});
  }

  Future<void> removeFile(Json m, Json a) async {
    final metas = <Json>[
      for (final x in (m['attachments'] as List? ?? const []))
        if (x['id'] != a['id']) clone(x),
    ];
    await c.save('meeting', {...m, 'attachments': metas});
  }

  Future<void> delete(Json m) async {
    final yes = await _confirm(context, 'Удалить совещание?', m['title'] as String, action: 'Удалить');
    if (yes) await c.save('meeting', m, deleted: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final list = c.data.visible('meeting').toList()
        ..sort((a, b) {
          final d = (b['date'] as String).compareTo(a['date'] as String);
          return d != 0 ? d : (a['timeFrom'] as String).compareTo(b['timeFrom'] as String);
        });
      return Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: c.busy ? null : () => open(),
          icon: const Icon(Icons.meeting_room_outlined),
          label: const Text('Совещание'),
        ),
        body: list.isEmpty
            ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Совещаний нет. Нажмите «Совещание», чтобы создать первое.', textAlign: TextAlign.center)))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i];
                  final att = (m['attachments'] as List? ?? const []);
                  final names = involvedNames(c.data, m, short: true);
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    clipBehavior: Clip.antiAlias,
                    child: ColorStripe(
                      colorKey: m['color'],
                      child: Column(children: [
                        ListTile(
                          leading: const Icon(Icons.meeting_room_outlined),
                          title: Text(m['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${_dateLabel(m['date'])} • ${m['timeFrom']}–${m['timeTo']}'
                            '${names.isEmpty ? '' : '\nЗадействованы: ${names.join(', ')}'}'
                            '${(m['notes'] as String? ?? '').isEmpty ? '' : '\n${m['notes']}'}',
                          ),
                          isThreeLine: true,
                          onTap: c.busy ? null : () => open(m),
                          trailing: IconButton(
                            tooltip: 'Удалить совещание',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: c.busy ? null : () => delete(m),
                          ),
                        ),
                        ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                          leading: const Icon(Icons.attach_file),
                          title: Text('Материалы (${att.length})'),
                          subtitle: const Text('Рисунки (PDF/Word), файлы, фото, голос, видео'),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: AttachmentsSection(
                                controller: c,
                                attachments: [for (final a in att) clone(a)],
                                busy: c.busy,
                                onAdd: (s) => addFiles(m, s),
                                onRemove: (a) => removeFile(m, a),
                              ),
                            ),
                          ],
                        ),
                      ]),
                    ),
                  );
                },
              ),
      );
    },
  );
}

class MeetingEditorPage extends StatefulWidget {
  final AppController controller;
  final Json? old;
  const MeetingEditorPage({super.key, required this.controller, this.old});
  @override
  State<MeetingEditorPage> createState() => _MeetingEditorPageState();
}

class _MeetingEditorPageState extends State<MeetingEditorPage> {
  AppController get c => widget.controller;
  late final title = TextEditingController(text: widget.old?['title'] ?? '');
  late final notes = TextEditingController(text: widget.old?['notes'] ?? '');
  late DateTime date = DateTime.tryParse(widget.old?['date'] ?? '') ?? DateTime.now();
  late TimeOfDay from = _parseTime(widget.old?['timeFrom']) ?? const TimeOfDay(hour: 10, minute: 0);
  late TimeOfDay to = _parseTime(widget.old?['timeTo']) ?? const TimeOfDay(hour: 11, minute: 0);
  late List<String> people = [for (final id in (widget.old?['people'] as List?) ?? const []) id as String];
  late List<Json> attachments = [for (final a in widget.old?['attachments'] ?? const []) clone(a)];
  late String? color = widget.old?['color'];
  bool importing = false;
  String? error;

  static TimeOfDay? _parseTime(dynamic v) {
    if (v is! String || !RegExp(r'^\d{2}:\d{2}$').hasMatch(v)) return null;
    final p = v.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  Future<void> addFiles(Future<List<PickedFile>> Function() source) async {
    setState(() { importing = true; error = null; });
    try {
      for (final f in await source()) {
        final meta = await c.files.import(f.path, name: f.name, kind: f.kind);
        if (!mounted) return;
        setState(() => attachments.add(meta));
      }
    } catch (e) {
      if (mounted) setState(() => error = 'Не удалось добавить файл: $e');
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  void save() {
    if (title.text.trim().isEmpty) {
      setState(() => error = 'Введите тему совещания');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      ...?widget.old,
      'id': widget.old?['id'] ?? uuid.v4(),
      'title': title.text.trim(),
      'date': meetingDate(date),
      'timeFrom': meetingTime(from),
      'timeTo': meetingTime(to),
      'people': people,
      'notes': notes.text.trim(),
      'attachments': attachments,
      if (color != null) 'color': color,
    }..removeWhere((k, v) => k == 'color' && v == null));
  }

  @override
  void dispose() {
    title.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.old == null ? 'Новое совещание' : 'Совещание'),
      actions: [TextButton(onPressed: importing ? null : save, child: const Text('Сохранить'))],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AttachmentsSection(
              controller: c,
              attachments: attachments,
              busy: importing,
              onAdd: addFiles,
              onRemove: (a) => setState(() => attachments.remove(a)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: title,
              autofocus: widget.old == null,
              decoration: const InputDecoration(labelText: 'Тема совещания'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text('Дата: ${_dateLabel(meetingDate(date))}'),
              trailing: TextButton(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => date = d);
                },
                child: const Text('Изменить'),
              ),
            ),
            Row(children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text('С: ${meetingTime(from)}'),
                  onTap: () async {
                    final t = await showTimePicker(context: context, initialTime: from);
                    if (t != null) setState(() => from = t);
                  },
                ),
              ),
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text('По: ${meetingTime(to)}'),
                  onTap: () async {
                    final t = await showTimePicker(context: context, initialTime: to);
                    if (t != null) setState(() => to = t);
                  },
                ),
              ),
            ]),
            PeopleField(controller: c, selected: people, onChanged: (v) => setState(() => people = v)),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Заметки / повестка'),
            ),
            const SizedBox(height: 12),
            ColorPicker(value: color, onChanged: (k) => setState(() => color = k)),
            if (error != null)
              Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
    ),
  );
}
