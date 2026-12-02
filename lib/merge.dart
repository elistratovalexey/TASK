/// Авто-слияние конфликтующих версий, если правки не пересекаются.
library;

bool _eq(dynamic a, dynamic b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) { if (!b.containsKey(k) || !_eq(a[k], b[k])) return false; }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) { if (!_eq(a[i], b[i])) return false; }
    return true;
  }
  return a == b;
}

/// null = конфликт остаётся (правки одного поля разошлись).
Map<String, dynamic>? autoMerge(Map<String, dynamic> base, Map<String, dynamic> a, Map<String, dynamic> b) {
  final out = <String, dynamic>{};
  for (final k in {...base.keys, ...a.keys, ...b.keys}) {
    final bv = base[k], av = a[k], cv = b[k];
    final aCh = !_eq(av, bv), bCh = !_eq(cv, bv);
    if (aCh && bCh && !_eq(av, cv)) return null;
    out[k] = aCh ? av : (bCh ? cv : bv);
  }
  return out;
}