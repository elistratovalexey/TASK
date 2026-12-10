/// Обновления через GitHub Releases: версия, заметки, установщики, SHA-256.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'attachments.dart';
import 'updates.dart';

const githubRepo = 'elistratovalexey/TASK';

class GitHubUpdates {
  static Future<UpdateManifest?> latest() async {
    final r = await http.get(
      Uri.parse('https://api.github.com/repos/$githubRepo/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json'},
    );
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body) as Map;
    final tag = (j['tag_name'] as String? ?? '').replaceFirst(RegExp(r'^v'), '');
    final assets = (j['assets'] as List? ?? []);
    String? urlFor(String suffix) {
      for (final a in assets) {
        final n = a['name'] as String;
        if (n.endsWith(suffix)) return a['browser_download_url'] as String;
      }
      return null;
    }
    Map<String, dynamic>? meta;
    final uj = urlFor('update.json');
    if (uj != null) {
      final rr = await http.get(Uri.parse(uj));
      if (rr.statusCode == 200) meta = jsonDecode(rr.body) as Map<String, dynamic>;
    }
    final files = <String, Map<String, dynamic>>{};
    for (final (key, suffix) in [('windows', '.msix'), ('android', '.apk'), ('linux', '.deb')]) {
      final u = urlFor(suffix);
      if (u == null) continue;
      final m = (meta?['files'] as Map?)?[key] as Map?;
      files[key] = {
        'name': u.split('/').last,
        'url': u,
        'size': m?['size'] ?? 0,
        'sha256': m?['sha256'] ?? '',
      };
    }
    return UpdateManifest(tag, j['body'] as String? ?? '', j['published_at'] as String? ?? '', files);
  }

  static Future<File> download(UpdateManifest m, String key, Directory dir) async {
    final f = m.files[key]!;
    final target = File('${dir.path}/${f['name']}');
    final r = await http.get(Uri.parse(f['url'] as String));
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}');
    await target.writeAsBytes(r.bodyBytes);
    final expect = f['sha256'] as String? ?? '';
    if (expect.isNotEmpty && await sha256OfFile(target) != expect) {
      await target.delete();
      throw StateError('SHA-256 не совпал');
    }
    return target;
  }
}
