/// Превью вложений прямо в правой колонке: изображения, PDF, Word, Excel.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:printing/printing.dart';
import 'package:xml/xml.dart';

import 'controller.dart';

class AttachmentPreview extends StatelessWidget {
  final AppController c;
  final Json attachment;
  const AttachmentPreview({super.key, required this.c, required this.attachment});

  String get name => attachment['name'] as String? ?? 'файл';
  String get ext {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }
  bool get isImage => ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic'].contains(ext);
  bool get isPdf => ext == 'pdf';
  bool get isDoc => ['doc', 'docx', 'odt', 'rtf'].contains(ext);
  bool get isXls => ['xls', 'xlsx', 'ods', 'csv'].contains(ext);

  IconData get icon => isImage
      ? Icons.image_outlined
      : isPdf
          ? Icons.picture_as_pdf_outlined
          : isDoc
              ? Icons.description_outlined
              : isXls
                  ? Icons.table_chart_outlined
                  : Icons.insert_drive_file_outlined;

  Future<File> resolve() async {
    if (await c.files.available(attachment)) return c.files.file(attachment);
    return c.fetchAttachment(attachment);
  }

  Future<Uint8List?> pdfPreview(File f) async {
    try {
      final bytes = await f.readAsBytes();
      await for (final r in Printing.rasterPdf(bytes, dpi: 96)) {
        final img = await r.toImage();
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        if (bd != null) return bd.buffer.asUint8List();
      }
    } catch (_) {}
    return null;
  }

  Future<String> docText(File f) async {
    try {
      if (ext == 'csv' || ext == 'rtf') {
        final t = await f.readAsString();
        return t.split('\n').take(40).join('\n');
      }
      final zip = ZipDecoder().decodeBytes(await f.readAsBytes());
      final doc = zip.findFile('word/document.xml');
      if (doc == null) return '';
      final x = XmlDocument.parse(utf8.decode(doc.content as List<int>));
      return x
          .findAllElements('w:p')
          .map((p) => p.findAllElements('w:t').map((t) => t.innerText).join())
          .where((s) => s.trim().isNotEmpty)
          .take(40)
          .join('\n');
    } catch (_) {
      return '';
    }
  }

  Future<List<List<String>>> xlsRows(File f) async {
    try {
      if (ext == 'csv') {
        final lines = await f.readAsLines();
        return lines.take(8).map((l) => l.split(RegExp(r'[;,\t]')).take(6).toList()).toList();
      }
      final zip = ZipDecoder().decodeBytes(await f.readAsBytes());
      final shared = <String>[];
      final ss = zip.findFile('xl/sharedStrings.xml');
      if (ss != null) {
        final x = XmlDocument.parse(utf8.decode(ss.content as List<int>));
        for (final si in x.findAllElements('si')) {
          shared.add(si.findAllElements('t').map((t) => t.innerText).join());
        }
      }
      final sheet = zip.findFile('xl/worksheets/sheet1.xml');
      if (sheet == null) return [];
      final x = XmlDocument.parse(utf8.decode(sheet.content as List<int>));
      final rows = <List<String>>[];
      for (final row in x.findAllElements('row').take(8)) {
        final cells = <String>[];
        for (final cell in row.findAllElements('c').take(6)) {
          final t = cell.getAttribute('t');
          final v = cell.getElement('v')?.innerText ?? cell.getElement('is')?.innerText ?? '';
          if (t == 's') {
            final i = int.tryParse(v) ?? -1;
            cells.add(i >= 0 && i < shared.length ? shared[i] : '');
          } else {
            cells.add(v);
          }
        }
        rows.add(cells);
      }
      return rows;
    } catch (_) {
      return [];
    }
  }

  Widget fallback(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, height: 1.4))),
        ]),
      );

  Widget loading() => const SizedBox(height: 120, child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: cs.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          IconButton(
            tooltip: 'Открыть файл',
            iconSize: 18,
            onPressed: () async {
              try {
                final f = await resolve();
                await OpenFilex.open(f.path);
              } catch (_) {}
            },
            icon: const Icon(Icons.open_in_new),
          ),
        ]),
        const SizedBox(height: 8),
        FutureBuilder<File>(
          future: resolve(),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return loading();
            if (snap.hasError || !snap.hasData) return fallback('Файл добавлен на другом устройстве. Подключите облако и нажмите «Открыть файл».');
            final f = snap.data!;
            if (isImage) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: Image.file(
                    f,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => fallback('Не удалось прочитать изображение.'),
                  ),
                ),
              );
            }
            if (isPdf) {
              return FutureBuilder<Uint8List?>(
                future: pdfPreview(f),
                builder: (context, ps) {
                  if (ps.connectionState != ConnectionState.done) return loading();
                  final bytes = ps.data;
                  if (bytes == null) return fallback('PDF-документ. Нажмите «Открыть файл», чтобы просмотреть целиком.');
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: Image.memory(bytes, width: double.infinity, fit: BoxFit.contain),
                    ),
                  );
                },
              );
            }
            if (isDoc) {
              return FutureBuilder<String>(
                future: docText(f),
                builder: (context, ds) {
                  if (ds.connectionState != ConnectionState.done) return loading();
                  final t = (ds.data ?? '').trim();
                  if (t.isEmpty) return fallback('Документ Word. Нажмите «Открыть файл», чтобы просмотреть целиком.');
                  return Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 260),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(10)),
                    child: SingleChildScrollView(child: Text(t, style: const TextStyle(fontSize: 12, height: 1.5))),
                  );
                },
              );
            }
            if (isXls) {
              return FutureBuilder<List<List<String>>>(
                future: xlsRows(f),
                builder: (context, xs) {
                  if (xs.connectionState != ConnectionState.done) return loading();
                  final rows = xs.data ?? [];
                  if (rows.isEmpty) return fallback('Таблица Excel. Нажмите «Открыть файл», чтобы просмотреть целиком.');
                  return Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 260),
                    decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(10)),
                    child: SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowHeight: 30,
                          dataRowMinHeight: 26,
                          dataRowMaxHeight: 40,
                          columns: [
                            for (var i = 0; i < (rows.first.isEmpty ? 1 : rows.first.length); i++)
                              DataColumn(label: Text(String.fromCharCode(65 + i), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                          ],
                          rows: [
                            for (final r in rows.skip(1))
                              DataRow(cells: [
                                for (var i = 0; i < (rows.first.isEmpty ? 1 : rows.first.length); i++)
                                  DataCell(Text(i < r.length ? r[i] : '', style: const TextStyle(fontSize: 11))),
                              ]),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }
            return fallback('Файл готов к открытию во внешнем приложении.');
          },
        ),
      ]),
    );
  }
}
