/// Экспорт/публикация/импорт календаря.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'calendar_sync.dart';
import 'controller.dart';

class CalendarSyncPage extends StatefulWidget {
  final AppController controller;
  const CalendarSyncPage({super.key, required this.controller});
  @override
  State<CalendarSyncPage> createState() => _CalendarSyncPageState();
}

class _CalendarSyncPageState extends State<CalendarSyncPage> {
  String status = '';
  @override
  Widget build(BuildContext context) {
    final sync = CalendarSync(widget.controller);
    return Scaffold(
      appBar: AppBar(title: const Text('Календарь (.ics)')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Экспорт задач в календарь, публикация фида в облако и импорт событий обратно.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.ios_share),
          label: const Text('Экспорт .ics / поделиться'),
          onPressed: () async {
            final dir = await getTemporaryDirectory();
            final f = File('${dir.path}/moi_proekty.ics');
            await f.writeAsString(exportIcs(widget.controller.data.visible('task')));
            await Share.shareXFiles([XFile(f.path)], text: 'Календарь «Мои проекты»');
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Опубликовать фид в облако'),
          onPressed: () async {
            await sync.publish();
            setState(() => status = 'Фид calendar_ics.json опубликован.');
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.cloud_download),
          label: const Text('Импортировать события из облака'),
          onPressed: () async {
            final n = await sync.importFromCloud();
            setState(() => status = 'Импортировано событий: $n');
          },
        ),
        if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(status)),
      ]),
    );
  }
}