/// Ярлыки长按 иконки приложения (Android).
library;

import 'package:quick_actions/quick_actions.dart';

class AppShortcuts {
  static const newTask = 'new_task', calendar = 'calendar', shopping = 'shopping';
  static Future<void> init(void Function(String type) onLaunch) async {
    final qa = QuickActions();
    await qa.initialize(onLaunch);
    await qa.setShortcutItems(const [
      ShortcutItem(type: newTask, localizedTitle: 'Новая задача'),
      ShortcutItem(type: calendar, localizedTitle: 'Календарь занятости'),
      ShortcutItem(type: shopping, localizedTitle: 'Покупки'),
    ]);
  }
}