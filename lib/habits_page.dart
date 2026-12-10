/// Экран привычек: отметка за сегодня, стрик, неделя.
library;

import 'package:flutter/material.dart';
import 'controller.dart';
import 'domain.dart';
import 'habits.dart';

class HabitsPage extends StatefulWidget {
  final AppController controller;
  const HabitsPage({super.key, required this.controller});
  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  AppController get c => widget.controller;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hs = habits(c.data.visible('task'));
    return Scaffold(
      appBar: AppBar(title: const Text('Привычки')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (hs.isEmpty) const Text('Отметьте задачу как привычку в редакторе задачи.'),
        for (final h in hs)
          Card(child: ListTile(
            title: Text(h['title'] as String),
            subtitle: Row(children: [
              Text('🔥 ${streak([for (final x in (h['habitLog'] as List? ?? [])) x as String], now: now)} дн. '),
              for (var i = 6; i >= 0; i--)
                Icon(
                  checkedOn([for (final x in (h['habitLog'] as List? ?? [])) x as String], now.subtract(Duration(days: i)))
                      ? Icons.circle : Icons.circle_outlined,
                  size: 12,
                  color: i == 0 ? Theme.of(context).colorScheme.primary : null,
                ),
            ]),
            trailing: FilledButton.tonal(
              onPressed: checkedOn([for (final x in (h['habitLog'] as List? ?? [])) x as String], now)
                  ? null
                  : () async { await c.save('task', checkIn(h, now)); setState(() {}); },
              child: const Text('Отметить'),
            ),
          )),
      ]),
    );
  }
}