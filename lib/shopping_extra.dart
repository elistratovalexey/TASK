/// Шаринг списка (QR/текст), бюджет и цены, штрихкоды. Чистая логика.
library;

import 'dart:convert';

double? parseQty(String? s) {
  if (s == null) return null;
  final m = RegExp(r'^\s*(\d+(?:[.,]\d+)?)').firstMatch(s);
  return m == null ? null : double.tryParse(m.group(1)!.replaceAll(',', '.'));
}

double itemTotal(Map item) {
  final price = (item['price'] as num?)?.toDouble() ?? 0;
  final qty = parseQty(item['qty'] as String?) ?? 1;
  return price * qty;
}

double listTotal(Map list) =>
    ((list['items'] as List?) ?? const []).fold(0.0, (s, i) => s + itemTotal(i as Map));

double? budgetLeft(Map list) {
  final b = (list['budget'] as num?)?.toDouble();
  return b == null ? null : b - listTotal(list);
}

String encodeShareList(Map list, {String? shopName}) => base64Url.encode(utf8.encode(jsonEncode({
      'v': 1,
      'date': list['date'],
      'shop': shopName,
      'items': [
        for (final i in (list['items'] as List? ?? const []))
          {'text': i['text'], 'qty': i['qty'], 'done': i['done'] == true, if (i['price'] != null) 'price': i['price']},
      ],
    })));

Map<String, dynamic>? decodeShareList(String raw) {
  try {
    final j = jsonDecode(utf8.decode(base64Url.decode(raw.trim()))) as Map;
    if (j['v'] != 1 || j['items'] is! List) return null;
    return Map<String, dynamic>.from(j);
  } catch (_) {
    return null;
  }
}