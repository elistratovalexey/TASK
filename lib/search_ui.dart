/// Панель поиска: строка, фильтр «Активные», сохранённые поиски.
library;

import 'package:flutter/material.dart';
import 'search.dart';
import 'search_store.dart';

class SearchPanel extends StatefulWidget {
  final SearchIndex index;
  final SavedSearchStore store;
  final ValueChanged<List<Map<String, dynamic>>> onResults;
  const SearchPanel({super.key, required this.index, required this.store, required this.onResults});
  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  final _ctrl = TextEditingController();
  SearchFilters _filters = const SearchFilters();
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  void _run() => widget.onResults(widget.index.query(_ctrl.text, filters: _filters));

  @override
  Widget build(BuildContext context) => Column(children: [
        TextField(
          controller: _ctrl,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Поиск по задачам и заметкам'),
          onChanged: (_) => _run(),
        ),
        Wrap(spacing: 6, children: [
          FilterChip(
            label: const Text('Активные'),
            selected: _filters.done == false,
            onSelected: (v) {
              setState(() => _filters = SearchFilters(done: v ? false : null, kind: _filters.kind, projectId: _filters.projectId, color: _filters.color, person: _filters.person, from: _filters.from, to: _filters.to));
              _run();
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.bookmarks_outlined),
            onSelected: (name) {
              final s = widget.store.all().firstWhere((e) => e['name'] == name);
              _ctrl.text = s['query'] as String;
              setState(() => _filters = SearchFilters.fromJson((s['filters'] as Map?)?.cast<String, dynamic>() ?? {}));
              _run();
            },
            itemBuilder: (_) => [for (final s in widget.store.all()) PopupMenuItem(value: s['name'] as String, child: Text(s['name'] as String))],
          ),
          IconButton(
            icon: const Icon(Icons.save_outlined),
            onPressed: () async {
              final name = _ctrl.text.trim();
              if (name.isEmpty) return;
              await widget.store.add(name, _ctrl.text, _filters);
              setState(() {});
            },
          ),
        ]),
      ]);
}