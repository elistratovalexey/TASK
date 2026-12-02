/// Сохранённые поиски (имя + запрос + фильтры) в SharedPreferences.
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'search.dart';

class SavedSearchStore {
  final SharedPreferences prefs;
  static const _key = 'saved_searches';
  SavedSearchStore(this.prefs);

  List<Map<String, dynamic>> all() =>
      (prefs.getStringList(_key) ?? []).map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

  Future<void> add(String name, String query, SearchFilters filters) async {
    final list = all()..removeWhere((e) => e['name'] == name);
    list.add({'name': name, 'query': query, 'filters': filters.toJson()});
    await prefs.setStringList(_key, list.map(jsonEncode).toList());
  }

  Future<void> remove(String name) async {
    final list = all()..removeWhere((e) => e['name'] == name);
    await prefs.setStringList(_key, list.map(jsonEncode).toList());
  }
}