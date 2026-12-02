/// P4: бюджет/цены/штрихкоды покупок и теги/ссылки/Markdown базы знаний.
library;

import 'controller.dart';
import 'domain.dart';
import 'knowledge_extra.dart';
import 'shopping_extra.dart';

extension ControllerP4 on AppController {
  Future<bool> setListBudget(Json list, double? budget) {
    final updated = clone(list);
    if (budget == null) { updated.remove('budget'); } else { updated['budget'] = budget; }
    return save('purchase_list', updated);
  }

  Future<bool> setItemPrice(Json list, String itemId, double? price) {
    final updated = clone(list);
    for (final i in updated['items'] as List) {
      if (i['id'] == itemId) {
        if (price == null) { i.remove('price'); } else { i['price'] = price; }
      }
    }
    return save('purchase_list', updated);
  }

  Future<bool> setProductBarcode(Json product, String? code) {
    final updated = clone(product);
    if (code == null || code.isEmpty) { updated.remove('barcode'); } else { updated['barcode'] = code; }
    return save('product', updated);
  }

  Json? productByBarcode(String code) {
    final hit = data.visible('product').where((p) => p['barcode'] == code).toList();
    return hit.isEmpty ? null : hit.first;
  }

  Future<bool> setNoteTags(Json note, List<String> tags) =>
      save('note', {...clone(note), 'tags': normalizeTags(tags)});

  Future<bool> setNoteLinks(Json note, List<String> ids) =>
      save('note', {...clone(note), 'links': ids});

  String noteMarkdown(Json note) => noteToMarkdown(
        note,
        children: data.visible('note').where((n) => n['parentId'] == note['id']).toList(),
      );
}