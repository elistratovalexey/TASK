/// Теги, обратные ссылки, Markdown-экспорт записи.
library;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'knowledge_extra.dart';

class TagsField extends StatefulWidget {
  final List<String> tags;
  final ValueChanged<List<String>> onChanged;
  const TagsField({super.key, required this.tags, required this.onChanged});
  @override
  State<TagsField> createState() => _TagsFieldState();
}

class _TagsFieldState extends State<TagsField> {
  final ctl = TextEditingController();
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  void add() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    widget.onChanged(normalizeTags([...widget.tags, t]));
    ctl.clear();
  }
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, children: [
          for (final t in widget.tags)
            Chip(label: Text(t), onDeleted: () => widget.onChanged(widget.tags.where((x) => x != t).toList())),
        ]),
        TextField(controller: ctl, decoration: const InputDecoration(labelText: 'Тег'), onSubmitted: (_) => add()),
      ]);
}

class BacklinksPanel extends StatelessWidget {
  final List<Map<String, dynamic>> notes;
  final String id;
  final void Function(Map<String, dynamic> note) onOpen;
  const BacklinksPanel({super.key, required this.notes, required this.id, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final links = backlinks(notes, id);
    if (links.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ссылаются на эту запись (${links.length})'),
      for (final n in links)
        ListTile(dense: true, title: Text(n['title'] as String), onTap: () => onOpen(n)),
    ]);
  }
}

class MarkdownExportButton extends StatelessWidget {
  final String markdown;
  const MarkdownExportButton({super.key, required this.markdown});
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        icon: const Icon(Icons.description_outlined),
        label: const Text('Markdown'),
        onPressed: () => Share.share(markdown),
      );
}