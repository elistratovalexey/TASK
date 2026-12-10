/// Вставка/выбор .ics и импорт событий как задач.
library;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'ics.dart';

class IcsImportPage extends StatefulWidget {
  final AppController controller;
  const IcsImportPage({super.key, required this.controller});
  @override
  State<IcsImportPage> createState() => _IcsImportPageState();
}

class _IcsImportPageState extends State<IcsImportPage> {
  final ctl = TextEditingController();
  String pid = '';
  @override
  void initState() {
    super.initState();
    final ps = widget.controller.data.visible('project');
    pid = ps.isEmpty ? '' : ps.first['id'] as String;
  }
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final events = parseIcs(ctl.text);
    final projects = widget.controller.data.visible('project');
    return Scaffold(
      appBar: AppBar(title: const Text('Импорт календаря (.ics)')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: ctl, maxLines: 6, decoration: const InputDecoration(hintText: 'BEGIN:VCALENDAR…'), onChanged: (_) => setState(() {})),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.file_open),
          label: const Text('Выбрать файл .ics'),
          onPressed: () async {
            final f = await openFile(acceptedTypeGroups: const [XTypeGroup(label: 'ICS', extensions: ['ics'])]);
            if (f != null) { ctl.text = await f.readAsString(); setState(() {}); }
          },
        ),
        DropdownButtonFormField<String>(
          initialValue: pid,
          decoration: const InputDecoration(labelText: 'Проект для событий'),
          items: projects.map((p) => DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String))).toList(),
          onChanged: (v) => setState(() => pid = v!),
        ),
        Text('Событий: ${events.length}'),
        for (final e in events.take(50))
          ListTile(dense: true, title: Text(e['summary'] as String), subtitle: Text('${e['start'] ?? '—'}')),
        FilledButton(
          onPressed: events.isEmpty || pid.isEmpty ? null : () async {
            for (final e in events) {
              await widget.controller.save('task', icsToTask(e, pid));
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: Text('Импортировать ${events.length}'),
        ),
      ]),
    );
  }
}