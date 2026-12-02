/// PDF-отчёт по задачам (пакет pdf).
library;

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> tasksPdf(List<Map<String, dynamic>> tasks, {String title = 'Мои проекты'}) async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    build: (ctx) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 12),
        for (final t in tasks)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Text(
              '${t['title'] ?? ''} | ${t['due'] ?? '—'} | ${t['done'] == true ? 'Выполнена' : 'Активна'}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
      ],
    ),
  ));
  return doc.save();
}