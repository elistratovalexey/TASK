/// Обвязка P1 поверх существующего AppController (extension, без правок класса).
library;

import 'controller.dart';
import 'notification_actions.dart';
import 'search.dart';

extension ControllerP1 on AppController {
  /// Применяет нажатия кнопок уведомления, накопленные в фоне.
  Future<int> applyPendingNotificationActions() async {
    final pending = readPendingActions(prefs);
    if (pending.isEmpty) return 0;
    await prefs.remove(kPendingActions);
    var n = 0;
    for (final j in pending) {
      final matches = data.visible('task').where((t) => t['id'] == j['task']).toList();
      if (matches.isEmpty) continue;
      final t = matches.first;
      if (j['action'] == kActionComplete) {
        if (await complete(t)) n++;
      } else if (j['action'] == kActionSnooze) {
        final until = snoozeUntil(DateTime.now());
        if (await save('task', {...t, 'reminder': until.toUtc().toIso8601String()})) n++;
      }
    }
    return n;
  }

  /// Авто-перенос сроков по предложениям планировщика (опция в настройках).
  Future<bool> autoApplySuggestions() async {
    if (!(prefs.getBool('auto_apply_suggestions') ?? false)) return false;
    final s = plan().suggestions;
    if (s.isEmpty) return false;
    return applySuggestions(s);
  }

  List<Map<String, dynamic>> search(String query, {SearchFilters filters = const SearchFilters()}) =>
      SearchIndex.build(data.visible('task') + data.visible('note')).query(query, filters: filters);
}