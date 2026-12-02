/// Теги, обратные ссылки и Markdown-экспорт записей. Чистая логика.
library;

List<String> normalizeTags(dynamic value) {
  final Iterable<String> src = value is List
      ? value.map((e) => e.toString())
      : (value is String ? value.split(',') : const <String>[]);
  final out = <String>[];
  for (final t in src) {
    final s = t.trim().toLowerCase();
    if (s.isNotEmpty && !out.contains(s)) out.add(s);
  }
  return out;
}

List<Map<String, dynamic>> backlinks(List<Map<String, dynamic>> notes, String id) =>
    notes.where((n) => ((n['links'] as List?) ?? const []).contains(id)).toList();

String noteToMarkdown(Map note, {List<Map> children = const []}) {
  final b = StringBuffer('# ${note['title']}\n\n');
  if ((note['text'] as String?)?.isNotEmpty == true) b.writeln('${note['text']}\n');
  final tags = normalizeTags(note['tags']);
  if (tags.isNotEmpty) b.writeln('Теги: ${tags.join(', ')}\n');
  for (final c in (note['checklist'] as List?) ?? const []) {
    b.writeln('- [${c['done'] == true ? 'x' : ' '}] ${c['text']}');
  }
  for (final ch in children) {
    b.writeln('\n## ${ch['title']}\n');
    if ((ch['text'] as String?)?.isNotEmpty == true) b.writeln('${ch['text']}\n');
  }
  return b.toString();
}