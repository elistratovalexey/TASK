/// QR/шаринг/импорт списка, бюджет, сканер штрихкода.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'shopping_extra.dart';

class ShareListDialog extends StatelessWidget {
  final Map list;
  final String? shopName;
  const ShareListDialog({super.key, required this.list, this.shopName});
  @override
  Widget build(BuildContext context) {
    final payload = encodeShareList(list, shopName: shopName);
    return AlertDialog(
      title: const Text('Поделиться списком'),
      content: SizedBox(
        width: 320,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          QrImageView(data: payload, size: 220),
          const SizedBox(height: 8),
          SelectableText(payload, maxLines: 3),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть')),
        FilledButton(
          onPressed: () => Share.share(payload),
          child: const Text('Отправить'),
        ),
      ],
    );
  }
}

class ImportListDialog extends StatelessWidget {
  final void Function(Map<String, dynamic> payload) onImport;
  const ImportListDialog({super.key, required this.onImport});
  @override
  Widget build(BuildContext context) {
    final ctl = TextEditingController();
    return AlertDialog(
      title: const Text('Принять список'),
      content: TextField(controller: ctl, maxLines: 4, decoration: const InputDecoration(hintText: 'Вставьте код списка')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(
          onPressed: () {
            final p = decodeShareList(ctl.text);
            if (p != null) { Navigator.pop(context); onImport(p); }
          },
          child: const Text('Принять'),
        ),
      ],
    );
  }
}

class ScanBarcodePage extends StatelessWidget {
  final void Function(String code) onCode;
  const ScanBarcodePage({super.key, required this.onCode});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Штрихкод')),
        body: MobileScanner(onDetect: (cap) {
          for (final b in cap.barcodes) {
            final v = b.rawValue;
            if (v != null) { Navigator.pop(context); onCode(v); return; }
          }
        }),
      );
}

class BudgetField extends StatelessWidget {
  final double? value;
  final ValueChanged<double?> onChanged;
  const BudgetField({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => TextFormField(
        initialValue: value?.toString() ?? '',
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: const InputDecoration(labelText: 'Бюджет списка'),
        onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.'))),
      );
}