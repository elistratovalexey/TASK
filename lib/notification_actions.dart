/// Действия в уведомлении: «Выполнить» / «Отложить». Очередь в prefs,
/// применяется в главном изоляте (background-isolate не трогает Dataset).
library;

import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kActionComplete = 'complete';
const kActionSnooze = 'snooze';
const kPendingActions = 'pending_notification_actions';
const kSnoozeMinutes = 60;

DateTime snoozeUntil(DateTime now, [int minutes = kSnoozeMinutes]) =>
    now.add(Duration(minutes: minutes));

AndroidNotificationDetails taskDetailsWithActions() => const AndroidNotificationDetails(
      'project_tasks_v2', 'Задачи проектов',
      channelDescription: 'Напоминания о ваших задачах',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      actions: [
        AndroidNotificationAction(kActionComplete, 'Выполнить'),
        AndroidNotificationAction(kActionSnooze, 'Отложить на 1 ч'),
      ],
    );

Future<void> queueNotificationAction(String? payload, String? actionId) async {
  if (payload == null || actionId == null) return;
  final prefs = await SharedPreferences.getInstance();
  final list = prefs.getStringList(kPendingActions) ?? [];
  list.add(jsonEncode({'task': payload, 'action': actionId, 'at': DateTime.now().toUtc().toIso8601String()}));
  await prefs.setStringList(kPendingActions, list);
}

@pragma('vm:entry-point')
void notificationBackgroundHandler(NotificationResponse r) =>
    queueNotificationAction(r.payload, r.actionId);

void notificationForegroundHandler(NotificationResponse r) =>
    queueNotificationAction(r.payload, r.actionId);

List<Map<String, dynamic>> readPendingActions(SharedPreferences prefs) =>
    (prefs.getStringList(kPendingActions) ?? [])
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .toList();