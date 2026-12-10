/// Pomodoro-таймер: фиксирует начало работы и считает фактическое время.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';

class FocusTimerPage extends StatefulWidget {
  final AppController controller;
  final Json task;
  const FocusTimerPage({super.key, required this.controller, required this.task});
  @override
  State<FocusTimerPage> createState() => _FocusTimerPageState();
}

class _FocusTimerPageState extends State<FocusTimerPage> {
  Timer? timer;
  bool running = false;
  late int left = (widget.controller.prefs.getInt('focus_minutes') ?? 25) * 60;
  late int pomodoros = (widget.task['pomodoros'] as int?) ?? 0;
  @override
  void dispose() { timer?.cancel(); super.dispose(); }
  void start() async {
    if (widget.task['startedAt'] == null) await widget.controller.start(widget.task);
    setState(() => running = true);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => left--);
      if (left <= 0) {
        timer?.cancel();
        pomodoros++;
        widget.controller.save('task', {...widget.task, 'pomodoros': pomodoros});
        setState(() { running = false; left = (widget.controller.prefs.getInt('focus_minutes') ?? 25) * 60; });
      }
    });
  }
  void pause() { timer?.cancel(); setState(() => running = false); }
  @override
  Widget build(BuildContext context) {
    final m = (left ~/ 60).toString().padLeft(2, '0');
    final s = (left % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text('Фокус: ${widget.task['title']}')),
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('$m:$s', style: Theme.of(context).textTheme.displayLarge),
        Text('Помидоров: $pomodoros'),
        const SizedBox(height: 24),
        Wrap(spacing: 12, children: [
          FilledButton(onPressed: running ? pause : start, child: Text(running ? 'Пауза' : 'Старт')),
          OutlinedButton(onPressed: () { timer?.cancel(); setState(() { running = false; left = (widget.controller.prefs.getInt('focus_minutes') ?? 25) * 60; }); }, child: const Text('Сброс')),
          FilledButton.tonal(onPressed: () async { await widget.controller.complete(widget.task); if (context.mounted) Navigator.pop(context); }, child: const Text('Завершить задачу')),
        ]),
      ])),
    );
  }
}