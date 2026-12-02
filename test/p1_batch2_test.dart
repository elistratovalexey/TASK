import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_reminders/notification_actions.dart';
import 'package:project_reminders/search.dart';
import 'package:project_reminders/search_store.dart';
import 'package:project_reminders/search_ui.dart';

void main() {
  test('snooze', () {
    expect(snoozeUntil(DateTime(2026, 11, 29, 10), 60), DateTime(2026, 11, 29, 11));
  });

  test('saved searches roundtrip', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SavedSearchStore(await SharedPreferences.getInstance());
    await s.add('горелки', 'горелку', const SearchFilters(done: false));
    expect(s.all().single['name'], 'горелки');
    expect(SearchFilters.fromJson(s.all().single['filters'] as Map<String, dynamic>).done, false);
    await s.remove('горелки');
    expect(s.all(), isEmpty);
  });

  testWidgets('search panel returns matches', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final idx = SearchIndex.build([{'id': '1', 'kind': 'task', 'title': 'Проверить горелку', 'done': false}]);
    List<Map<String, dynamic>>? got;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SearchPanel(index: idx, store: SavedSearchStore(p), onResults: (r) => got = r))));
    await tester.enterText(find.byType(TextField), 'горелку');
    expect(got!.single['id'], '1');
  });
}