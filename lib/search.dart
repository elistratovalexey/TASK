/// Полнотекстовый поиск с фильтрами и сохранёнными поисками (чистая логика).
library;

class SearchFilters {
  final String? kind, projectId, color, person;
  final DateTime? from, to;
  final bool? done;
  const SearchFilters({this.kind, this.projectId, this.color, this.person, this.from, this.to, this.done});

  Map<String, dynamic> toJson() => {
        if (kind != null) 'kind': kind,
        if (projectId != null) 'projectId': projectId,
        if (color != null) 'color': color,
        if (person != null) 'person': person,
        if (from != null) 'from': from!.toIso8601String(),
        if (to != null) 'to': to!.toIso8601String(),
        if (done != null) 'done': done,
      };

  static SearchFilters fromJson(Map<String, dynamic> j) => SearchFilters(
        kind: j['kind'] as String?,
        projectId: j['projectId'] as String?,
        color: j['color'] as String?,
        person: j['person'] as String?,
        from: j['from'] == null ? null : DateTime.parse(j['from'] as String),
        to: j['to'] == null ? null : DateTime.parse(j['to'] as String),
        done: j['done'] as bool?,
      );

  bool matches(Map<String, dynamic> r) {
    if (kind != null && r['kind'] != kind) return false;
    if (projectId != null && r['projectId'] != projectId) return false;
    if (color != null && r['color'] != color) return false;
    if (done != null && (r['done'] == true) != done) return false;
    if (person != null) {
      final people = (r['people'] as List?) ?? const [];
      if (!people.any((p) => (p is Map ? p['name'] : p).toString().toLowerCase().contains(person!.toLowerCase()))) return false;
    }
    if (from != null || to != null) {
      final due = r['due'] == null ? null : DateTime.tryParse(r['due'].toString());
      if (due == null) return false;
      if (from != null && due.isBefore(from!)) return false;
      if (to != null && due.isAfter(to!)) return false;
    }
    return true;
  }
}

class SearchIndex {
  final List<Map<String, dynamic>> records;
  final Map<String, Set<int>> _index = {};
  SearchIndex._(this.records);

  static final _token = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  factory SearchIndex.build(Iterable<Map<String, dynamic>> records) {
    final list = records.toList();
    final idx = SearchIndex._(list);
    for (var i = 0; i < list.length; i++) {
      for (final t in idx._tokensOf(list[i])) {
        (idx._index[t] ??= {}).add(i);
      }
    }
    return idx;
  }

  Iterable<String> _tokensOf(Map<String, dynamic> r) sync* {
    final buf = StringBuffer();
    for (final k in ['title', 'notes', 'text', 'name']) {
      if (r[k] != null) buf.write('${r[k]} ');
    }
    for (final key in ['items', 'checklist']) {
      for (final it in (r[key] as List?) ?? const []) {
        if (it is Map && it['text'] != null) buf.write('${it['text']} ');
      }
    }
    for (final p in (r['people'] as List?) ?? const []) {
      buf.write('${p is Map ? p['name'] : p} ');
    }
    for (final m in _token.allMatches(buf.toString().toLowerCase())) {
      yield m.group(0)!;
    }
  }

  List<Map<String, dynamic>> query(String text, {SearchFilters filters = const SearchFilters()}) {
    final tokens = _token.allMatches(text.toLowerCase()).map((m) => m.group(0)!).toList();
    Iterable<int> ids;
    if (tokens.isEmpty) {
      ids = List.generate(records.length, (i) => i);
    } else {
      Set<int>? acc;
      for (final t in tokens) {
        final hit = _index[t] ?? const <int>{};
        acc = acc == null ? Set.of(hit) : acc.intersection(hit);
        if (acc.isEmpty) break;
      }
      ids = acc ?? const <int>{};
    }
    return [for (final i in ids) if (filters.matches(records[i])) records[i]];
  }
}