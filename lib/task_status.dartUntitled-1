/// Статусы Kanban, «жду ответа», MIT и перенос просроченных.
library;

import 'domain.dart';
import 'planner.dart';

const kanbanColumns = ['backlog', 'active', 'waiting', 'done'];
const kanbanTitles = {
  'backlog': 'Очередь',
  'active': 'В работе',
  'waiting': 'Жду ответа',
  'done': 'Выполнено',
};

String statusOf(Json t) {
  if (t['done'] == true) return 'done';
  if (t['waiting'] == true) return 'waiting';
  if (t['startedAt'] != null) return 'active';
  return 'backlog';
}

/// Перевод между backlog/active/waiting. «done» делает контроллер (repeat-логика).
Json applyStatus(Json t, String status, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final u = clone(t);
  switch (status) {
    case 'waiting':
      u['waiting'] = true;
      u['waitingSince'] ??= n.toUtc().toIso8601String();
      break;
    case 'active':
      u['waiting'] = false;
      u['startedAt'] ??= n.toUtc().toIso8601String();
      break;
    default:
      u['waiting'] = false;
      u['startedAt'] = null;
      u['finishedAt'] = null;
      u['done'] = false;
  }
  return u;
}

Json rollover(Json t, DateTime day, {String reason = 'Обзор дня: перенос'}) {
  final old = t['due'] == null ? null : DateTime.parse(t['due']).toLocal();
  final newDue = DateTime(day.year, day.month, day.day, old?.hour ?? 9, old?.minute ?? 0);
  return moveDue(t, newDue, reason: reason);
}

Json toggleMit(Json t, bool on) => {...clone(t), 'mit': on};

List<Json> mitTasks(List<Json> tasks) =>
    tasks.where((t) => t['mit'] == true && t['done'] != true).toList();

List<Json> waitingTasks(List<Json> tasks) =>
    tasks.where((t) => t['waiting'] == true && t['done'] != true).toList();

List<Json> overdueTasks(List<Json> tasks, {DateTime? now}) {
  final n = now ?? DateTime.now();
  return tasks
      .where((t) => t['done'] != true && t['due'] != null && DateTime.parse(t['due']).isBefore(n))
      .toList();
}