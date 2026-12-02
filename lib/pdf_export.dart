/// PDF-отчёт по задачам (пакет pdf).
library;

import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> tasksPdf(List<Map<String, dynamic>> tasks, {String title = 'Мои проекты'}) async {
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    build: (ctx) => [
      pw.Header(level: 0, text: title),
      pw.TableHelper.fromTextArray(
        headers: ['Задача', 'Проект', 'Срок', 'Статус', 'Оценка'],
        data: [
          for (final t in tasks)
            [
              t['title'] ?? '',
              t['projectId'] ?? '',
              t['due'] ?? '—',
              t['done'] == true ? 'Выполнена' : 'Активна',
              '${t['estimate'] ?? 60} мин',
            ],
        ],
        cellStyle: const pw.TextStyle(fontSize: 9),
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
      ),
    ],
  ));
  return doc.save();
}