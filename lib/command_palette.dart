/// Командная палитра (Ctrl+K): поиск по всем сущностям + быстрые команды.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';

class CommandPalette extends StatefulWidget {
  final AppController controller;
  final VoidCallback onQuickAdd, onFeatures, onSettings, onSync;
  final void Function(Json task) onOpenTask;
  const CommandPalette({super.key, required this.controller, required this.onQuickAdd, required this.onFeatures, required this.onSettings, required this.onSync, required this.onOpenTask});
  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final entries = <(IconData, String, VoidCallback)>[
      (Icons.bolt, 'Быстрая задача', widget.onQuickAdd),
      (Icons.auto_awesome, 'Новое в 1.4', widget.onFeatures),
      (Icons.settings, 'Настройки', widget.onSettings),
      (Icons.cloud_sync, 'Синхронизировать', widget.onSync),
      for (final t in c.data.visible('task')) (Icons.check_circle_outline, 'Задача: ${t['title']}', () => widget.onOpenTask(t)),
      for (final p in c.data.visible('project')) (Icons.folder_outlined, 'Проект: ${p['name']}', () {}),
      for (final n in c.data.visible('note')) (Icons.menu_book, 'Запись: ${n['title']}', () {}),
    ];
    final shown = entries.where((e) => q.isEmpty || e.$2.toLowerCase().contains(q.toLowerCase())).take(30).toList();
    return AlertDialog(
      title: const Text('Командная палитра'),
      content: SizedBox(width: 520, height: 420, child: Column(children: [
        TextField(autofocus: true, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Команда или название…'), onChanged: (v) => setState(() => q = v)),
        Expanded(child: ListView(children: [
          for (final e in shown)
            ListTile(leading: Icon(e.$1), title: Text(e.$2, maxLines: 1, overflow: TextOverflow.ellipsis), onTap: () { Navigator.pop(context); e.$3(); }),
        ])),
      ])),
    );
  }
}