/// Экран обновления через GitHub Releases.
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'controller.dart';
import 'controller_p5.dart';
import 'updates.dart';
import 'version.dart';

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
    if (m == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Обновление через GitHub')),
        body: Center(child: Text(status.isEmpty ? 'Загрузка сведений о релизе…' : status)),
      );
    }
    final newer = _cmpVer(m.version, appVersion) > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Обновление через GitHub')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Текущая версия: $appVersion'),
        Text('Последний релиз: ${m.version}'),
        if (m.notes.isNotEmpty) Text(m.notes, maxLines: 6, overflow: TextOverflow.ellipsis),
        if (status.isNotEmpty) Text(status),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: !newer || busy ? null : () async {
            final url = m.files[platformKey]?['url'] as String?;
            if (url == null) {
              setState(() => status = 'Для этой платформы установщик не опубликован.');
              return;
            }
            setState(() => busy = true);
            try {
              await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              setState(() => status = 'Скачивание открыто в браузере. После загрузки запустите установщик.');
            } catch (e) {
              setState(() => status = 'Ошибка: $e');
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
          child: Text(newer ? 'Скачать и установить ${m.version}' : 'Обновлений нет'),
        ),
      ]),
    );
  }
}
