import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/shopping_extra.dart';
import 'package:project_reminders/knowledge_extra.dart';

void main() {
  test('qty / total / budget', () {
    expect(parseQty('2 л'), 2);
    expect(parseQty('10 шт'), 10);
    final list = {'budget': 100, 'items': [
      {'text': 'Молоко', 'qty': '2 л', 'price': 30},
      {'text': 'Хлеб', 'qty': '1 шт', 'price': 20},
    ]};
    expect(listTotal(list), 80);
    expect(budgetLeft(list), 20);
  });

  test('share roundtrip', () {
    final list = {'date': '2026-11-29', 'items': [{'text': 'Молоко', 'qty': '2 л', 'done': false}]};
    final p = decodeShareList(encodeShareList(list, shopName: 'Ашан'));
    expect(p!['shop'], 'Ашан');
    expect((p['items'] as List).single['text'], 'Молоко');
    expect(decodeShareList('мусор'), null);
  });

  test('tags / backlinks / markdown', () {
    expect(normalizeTags(' А, б , а '), ['а', 'б']);
    final notes = [
      {'id': '1', 'title': 'A', 'links': ['2']},
      {'id': '2', 'title': 'B'},
    ];
    expect(backlinks(notes, '2').single['id'], '1');
    final md = noteToMarkdown({'title': 'B', 'text': 'текст', 'checklist': [{'text': 'п', 'done': true}]});
    expect(md, contains('# B'));
    expect(md, contains('- [x] п'));
  });
}