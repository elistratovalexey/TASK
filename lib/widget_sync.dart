/// Данные для Android-виджета «Сегодня».
library;

import 'package:home_widget/home_widget.dart';
import 'controller.dart';
import 'task_status.dart';

class WidgetSync {
  static Future<void> update(AppController c) async {
    final now = DateTime.now();
    final today = c.data.visible('task').where((t) =>
        t['done'] != true && t['due'] != null &&
        DateTime.parse(t['due']).toLocal().year == now.year &&
        DateTime.parse(t['due']).toLocal().month == now.month &&
        DateTime.parse(t['due']).toLocal().day == now.day).toList();
    final mit = mitTasks(c.data.visible('task'));
    await HomeWidget.saveWidgetData<int>('today_count', today.length);
    await HomeWidget.saveWidgetData<String>('today_next',
        today.isEmpty ? 'На сегодня задач нет' : today.first['title'] as String);
    await HomeWidget.saveWidgetData<String>('today_mit',
        mit.isEmpty ? '' : '★ ${mit.map((t) => t['title']).join(' · ')}');
    await HomeWidget.updateWidget(androidName: 'TodayWidget', iOSName: 'TodayWidget');
  }
}