/// Экран обновления через GitHub Releases.
library;

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'controller.dart';
import 'controller_p5.dart';
import 'updates.dart';
import 'version.dart';

class GitHubUpdatePage extends StatefulWidget {
  final AppController controller;
  const GitHubUpdatePage({super.key, required this.controller});
  @override
  State<GitHubUpdatePage> createState() => _GitHubUpdatePageState();
}

class _GitHubUpdatePageState extends State<GitHubUpdatePage> {
  UpdateManifest? manifest;
  String status = '';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    widget.controller.checkGitHubUpdate().then((m) {
      if (mounted) setState(() => manifest = m);
    }).catchError((e) {
      if (mounted) setState(() => status = 'GitHub: $e');
    });
  }
  @override
  Widget build(BuildContext context) {
    final m = manifest;
    final newer = m != null && _cmpVer(m.version, appVersion) > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Обновление через GitHub')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Текущая версия: $appVersion'),
        Text(m == null ? 'Загрузка сведений о релизе…' : 'Последний релиз: ${m.version}'),
        if (m != null && m.notes.isNotEmpty) Text(m.notes, maxLines: 6, overflow: TextOverflow.ellipsis),
        if (status.isNotEmpty) Text(status),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: !newer || busy ? null : () async {
            setState(() => busy = true);
            final mm = m;
            if (mm == null) return;
            try {
              final f = await widget.controller.downloadGitHubUpdate(mm);
              setState(() => status = 'Загружено: ${f.path}');
              await OpenFilex.open(f.path);
            } catch (e) {
              setState(() => status = 'Ошибка: $e');
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
          child: Text(newer ? 'Скачать и установить ${m?.version ?? ''}' : 'Обновлений нет'),
        ),
      ]),
    );
  }
}

int _cmpVer(String a, String b) {
  final pa = a.split('.').map(int.parse).toList();
  final pb = b.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}
