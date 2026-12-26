import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'domain.dart';
import 'export.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:pdf/widgets.dart' as pw;

/// One continuous line. Width is multiplied by stylus pressure per point.
class Stroke {
  final Color color;
  final double width;
  final bool eraser;
  final List<({Offset at, double pressure})> points = [];
  Stroke(this.color, this.width, {this.eraser = false});

  Json toJson() => {
    'color': color.value,
    'width': width,
    'eraser': eraser,
    'points': [
      for (final pt in points) {'x': pt.at.dx, 'y': pt.at.dy, 'p': pt.pressure},
    ],
  };

  static Stroke fromJson(Json j) {
    final s = Stroke(
      Color(j['color'] as int),
      (j['width'] as num).toDouble(),
      eraser: j['eraser'] == true,
    );
    for (final q in (j['points'] as List)) {
      s.points.add((
        at: Offset((q['x'] as num).toDouble(), (q['y'] as num).toDouble()),
        pressure: (q['p'] as num).toDouble(),
      ));
    }
    return s;
  }
}

class SketchPainter extends CustomPainter {
  final List<Stroke> strokes;
  final int revision;
  SketchPainter(this.strokes, this.revision);

  static void paintStrokes(Canvas canvas, Size size, List<Stroke> strokes) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.eraser ? Colors.white : s.color
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (s.points.length == 1) {
        final pt = s.points.first;
        canvas.drawCircle(
          pt.at,
          s.width * pt.pressure / 2,
          Paint()..color = paint.color,
        );
        continue;
      }
      for (var i = 1; i < s.points.length; i++) {
        final a = s.points[i - 1];
        final b = s.points[i];
        paint.strokeWidth = s.width * (a.pressure + b.pressure) / 2;
        canvas.drawLine(a.at, b.at, paint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) => paintStrokes(canvas, size, strokes);

  @override
  bool shouldRepaint(SketchPainter old) => old.revision != revision;
}

/// Full-screen drawing page. Returns a path to a PNG file or null.
class SketchPage extends StatefulWidget {
  /// Folder for the PNG file; the system temp folder by default.
  final Future<Directory> Function() directory;
  final List<List<Stroke>>? initial;
  const SketchPage({super.key, this.directory = getTemporaryDirectory, this.initial});
  @override
  State<SketchPage> createState() => _SketchPageState();
}

class _SketchPageState extends State<SketchPage> {
  static const colors = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
  ];
  static const widths = [2.0, 4.0, 8.0, 16.0];
  final pages = <List<Stroke>>[<Stroke>[]];
  int page = 0;
  List<Stroke> get strokes => pages[page];
  final redo = <Stroke>[];
  Color color = Colors.black;
  double width = 4;
  bool eraser = false;
  bool penOnly = false;
  bool saving = false;
  int revision = 0;
  Size canvasSize = Size.zero;
  int? activePointer;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      pages
        ..clear()
        ..addAll(widget.initial!);
    }
  }

  bool accepts(PointerEvent e) =>
      !penOnly ||
      e.kind == PointerDeviceKind.stylus ||
      e.kind == PointerDeviceKind.invertedStylus ||
      e.kind == PointerDeviceKind.mouse;

  double pressure(PointerEvent e) {
    if (e.kind != PointerDeviceKind.stylus &&
        e.kind != PointerDeviceKind.invertedStylus) {
      return 1;
    }
    final range = e.pressureMax - e.pressureMin;
    if (range <= 0) return 1;
    return (0.3 + 1.2 * ((e.pressure - e.pressureMin) / range)).clamp(0.3, 1.5);
  }

  void down(PointerDownEvent e) {
    if (activePointer != null || !accepts(e)) return;
    activePointer = e.pointer;
    final rubber = eraser || e.kind == PointerDeviceKind.invertedStylus;
    setState(() {
      strokes.add(
        Stroke(color, rubber ? width * 3 : width, eraser: rubber)
          ..points.add((at: e.localPosition, pressure: pressure(e))),
      );
      redo.clear();
      revision++;
    });
  }

  void move(PointerMoveEvent e) {
    if (e.pointer != activePointer) return;
    setState(() {
      strokes.last.points.add((at: e.localPosition, pressure: pressure(e)));
      revision++;
    });
  }

  void up(PointerEvent e) {
    if (e.pointer == activePointer) activePointer = null;
  }

  Future<Uint8List> render(List<Stroke> st) async {
    final ratio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    SketchPainter.paintStrokes(canvas, canvasSize, st);
    final image = await recorder.endRecording().toImage(
      (canvasSize.width * ratio).round(),
      (canvasSize.height * ratio).round(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<String> recognize(File png) async {
    if (!Platform.isAndroid) return '';
    try {
      final rec = TextRecognizer();
      final res = await rec.processImage(InputImage.fromFilePath(png.path));
      await rec.close();
      return res.text;
    } catch (_) {
      return '';
    }
  }

  /// Handwriting -> Word: every page is recognized (on Android) and embedded
  /// into a .docx together with its image; the file path is returned.
  Future<void> toWord() async {
    if (canvasSize.isEmpty) return;
    setState(() => saving = true);
    try {
      final dir = await widget.directory();
      final outPages = <({String text, Uint8List? image})>[];
      for (var i = 0; i < pages.length; i++) {
        final bytes = await render(pages[i]);
        final tmp = File(p.join(dir.path, 'sketch_page_${uuid.v4()}.png'));
        await tmp.writeAsBytes(bytes, flush: true);
        final text = await recognize(tmp);
        await tmp.delete();
        outPages.add((text: text, image: bytes));
      }
      final out = File(p.join(dir.path, 'sketch_${uuid.v4()}.docx'));
      await out.writeAsBytes(buildDocx(outPages), flush: true);
      final src = File(p.join(dir.path, 'sketch_${uuid.v4()}.sketch.json'));
      await src.writeAsBytes(
        utf8.encode(jsonEncode([for (final pg in pages) [for (final s in pg) s.toJson()]])),
        flush: true,
      );
      if (mounted) Navigator.pop(context, {'docx': out.path, 'json': src.path});
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Word не создан: $e')),
        );
      }
    }
  }

  Future<void> save() async {
    if (pages.every((p) => p.isEmpty) || canvasSize.isEmpty) return;
    setState(() => saving = true);
    try {
      final dir = await widget.directory();
      final doc = pw.Document();
      for (final pg in pages) {
        final bytes = await render(pg);
        final img = pw.MemoryImage(bytes);
        doc.addPage(pw.Page(build: (ctx) => pw.Center(child: pw.Image(img))));
      }
      final base = 'sketch_${uuid.v4()}';
      final pdf = File(p.join(dir.path, '$base.pdf'));
      await pdf.writeAsBytes(await doc.save(), flush: true);
      final src = File(p.join(dir.path, '$base.sketch.json'));
      await src.writeAsBytes(
        utf8.encode(jsonEncode([for (final pg in pages) [for (final s in pg) s.toJson()]])),
        flush: true,
      );
      if (mounted) Navigator.pop(context, {'pdf': pdf.path, 'json': src.path});
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Рисунок не сохранён: $e')),
        );
      }
    }
  }

  Future<bool> discard() async {
    if (pages.every((p) => p.isEmpty)) return true;
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Выйти без сохранения?'),
        content: const Text('Рисунок будет потерян.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Остаться'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    return yes == true;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: pages.every((p) => p.isEmpty),
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final navigator = Navigator.of(context);
      if (await discard()) navigator.pop();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Рисунок'),
        actions: [
          IconButton(
            tooltip: 'Расшифровать в Word',
            onPressed: saving ? null : toWord,
            icon: const Icon(Icons.description_outlined),
          ),
          IconButton(
            tooltip: 'Отменить',
            onPressed: strokes.isEmpty
                ? null
                : () => setState(() {
                    redo.add(strokes.removeLast());
                    revision++;
                  }),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Повторить',
            onPressed: redo.isEmpty
                ? null
                : () => setState(() {
                    strokes.add(redo.removeLast());
                    revision++;
                  }),
            icon: const Icon(Icons.redo),
          ),
          IconButton(
            tooltip: 'Очистить',
            onPressed: strokes.isEmpty
                ? null
                : () => setState(() {
                    redo
                      ..clear()
                      ..addAll(strokes.reversed);
                    strokes.clear();
                    revision++;
                  }),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            elevation: 1,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (final c in colors)
                    IconButton(
                      tooltip: 'Цвет',
                      onPressed: () => setState(() {
                        color = c;
                        eraser = false;
                      }),
                      icon: Icon(
                        !eraser && color == c
                            ? Icons.radio_button_checked
                            : Icons.circle,
                        color: c,
                      ),
                    ),
                  const VerticalDivider(),
                  for (final w in widths)
                    IconButton(
                      tooltip: 'Толщина ${w.toInt()}',
                      isSelected: width == w,
                      onPressed: () => setState(() => width = w),
                      icon: Container(
                        width: 24,
                        height: w.clamp(2, 14),
                        decoration: BoxDecoration(
                          color: width == w
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  const VerticalDivider(),
                  IconButton(
                    tooltip: 'Ластик',
                    isSelected: eraser,
                    onPressed: () => setState(() => eraser = !eraser),
                    icon: Icon(
                      Icons.auto_fix_normal,
                      color: eraser
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                  ),
                  FilterChip(
                    label: const Text('Только перо'),
                    tooltip: 'Касания ладонью и пальцем не рисуют',
                    selected: penOnly,
                    onSelected: (v) => setState(() => penOnly = v),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) {
                canvasSize = Size(box.maxWidth, box.maxHeight);
                return Listener(
                  onPointerDown: down,
                  onPointerMove: move,
                  onPointerUp: up,
                  onPointerCancel: up,
                  child: ClipRect(
                    child: CustomPaint(
                      size: canvasSize,
                      painter: SketchPainter(strokes, revision),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Material(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Предыдущая страница',
                    onPressed: page == 0 ? null : () => setState(() { page--; redo.clear(); revision++; }),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('${page + 1}/${pages.length}', style: const TextStyle(fontSize: 12)),
                  IconButton(
                    tooltip: 'Следующая страница',
                    onPressed: page >= pages.length - 1 ? null : () => setState(() { page++; redo.clear(); revision++; }),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  IconButton(
                    tooltip: 'Новая страница',
                    onPressed: () => setState(() { pages.add(<Stroke>[]); page = pages.length - 1; redo.clear(); revision++; }),
                    icon: const Icon(Icons.note_add_outlined),
                  ),
                  IconButton(
                    tooltip: 'Расшифровать в Word',
                    onPressed: saving ? null : toWord,
                    icon: const Icon(Icons.description_outlined),
                  ),
                  FilledButton(
                    onPressed: strokes.isEmpty || saving ? null : save,
                    child: const Text('Готово'),
                  ),
                ],
              ),
            ),
            ),
          ),
          if (saving) const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}
