/// PDF-отчёт по задачам с кириллическим шрифтом (Noto Sans через printing).
library;

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

Future<Uint8List> tasksPdf(List<Map<String, dynamic>> tasks, {String title = 'Мои проекты'}) async {
  pw.Font? cyr;
  try {
    cyr = await PdfGoogleFonts.notoSansRegular();
  } catch (_) {
    cyr = null; // офлайн — fallback на встроенный (кириллица может не отобразиться)
  }
  final base = cyr == null ? const pw.TextStyle(fontSize: 10) : pw.TextStyle(font: cyr, fontSize: 10);
  final head = cyr == null ? pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold) : pw.TextStyle(font: cyr, fontSize: 18, fontWeight: pw.FontWeight.bold);
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    build: (ctx) => [
      pw.Text(title, style: head),
      pw.SizedBox(height: 12),
      for (final t in tasks)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Text('${t['title'] ?? ''} | ${t['due'] ?? '—'} | ${t['done'] == true ? 'Выполнена' : 'Активна'}', style: base),
        ),
    ],
  ));
  return doc.save();
}