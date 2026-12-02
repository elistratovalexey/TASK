import 'package:flutter/material.dart';
import 'domain.dart';

const colors = <String, Color>{
  'Индиго': Colors.indigo,
  'Зелёный': Colors.teal,
  'Синий': Colors.blue,
  'Оранжевый': Colors.deepOrange,
};

const repeatNames = {
  'none': 'Не повторять',
  'daily': 'Ежедневно',
  'weekly': 'Еженедельно',
  'monthly': 'Ежемесячно',
};
int dueMoves(Json task) => ((task['dueHistory'] as List?) ?? const [])
    .where((h) => h['from'] != null)
    .length;
String dueChangeLabel(Json h) {
  if (h['from'] == null) return 'Срок назначен: ${dateLabel(h['to'])}';
  if (h['to'] == null) return 'Срок снят (был ${dateLabel(h['from'])})';
  final from = DateTime.parse(h['from']);
  final to = DateTime.parse(h['to']);
  final days = to.difference(from).inHours / 24;
  final shift = days.abs() < 1
      ? ''
      : ' (${days > 0 ? '+' : '−'}${days.abs().round()} дн.)';
  return '${dateLabel(h['from'])} → ${dateLabel(h['to'])}$shift';
}

/// Work time line for a task card.
String? workLabel(Json t, {DateTime? now}) {
  final spent = spentTime(t);
  if (spent != null) return 'Выполнено за ${durationLabel(spent)}';
  if (t['startedAt'] != null) {
    final s = DateTime.parse(t['startedAt']);
    final n = now ?? DateTime.now();
    return s.isAfter(n)
        ? 'Начало: ${dateLabel(t['startedAt'])}'
        : 'В работе ${durationLabel(n.difference(s))} (с ${dateLabel(t['startedAt'])})';
  }
  if (t['finishedAt'] != null) {
    return 'Выполнено: ${dateLabel(t['finishedAt'])}';
  }
  return null;
}
String dateLabel(String? value) {
  if (value == null) return 'Не задано';
  final d = DateTime.parse(value).toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}';
}
class WorkTimeEditor extends StatelessWidget {
  final String? startedAt;
  final String? finishedAt;
  final Future<String?> Function(String?) pick;
  final void Function(String? startedAt, String? finishedAt) onChanged;

  /// "Рассчитать": due time minus the estimate (null — no due time).
  final String? Function()? calcStart;
  const WorkTimeEditor({
    super.key,
    required this.startedAt,
    required this.finishedAt,
    required this.pick,
    required this.onChanged,
    this.calcStart,
  });

  static String nowIso() => DateTime.now().toUtc().toIso8601String();

  @override
  Widget build(BuildContext context) {
    final spent = spentTime({'startedAt': startedAt, 'finishedAt': finishedAt});
    final wrong = spent != null && spent.isNegative;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Начало выполнения: ${dateLabel(startedAt)}'),
        Wrap(
          children: [
            TextButton(
              onPressed: () => onChanged(nowIso(), finishedAt),
              child: const Text('Сейчас'),
            ),
            TextButton(
              onPressed: () async =>
                  onChanged(await pick(startedAt), finishedAt),
              child: const Text('Указать'),
            ),
            if (calcStart != null)
              Tooltip(
                message: 'Срок минус предполагаемое время',
                child: TextButton(
                  key: const ValueKey('calc-start'),
                  onPressed: calcStart!() == null
                      ? null
                      : () => onChanged(calcStart!(), finishedAt),
                  child: const Text('Рассчитать'),
                ),
              ),
            if (startedAt != null)
              TextButton(
                onPressed: () => onChanged(null, finishedAt),
                child: const Text('Убрать'),
              ),
          ],
        ),
        Text('Окончание выполнения: ${dateLabel(finishedAt)}'),
        Wrap(
          children: [
            TextButton(
              onPressed: () => onChanged(startedAt, nowIso()),
              child: const Text('Сейчас'),
            ),
            TextButton(
              onPressed: () async =>
                  onChanged(startedAt, await pick(finishedAt)),
              child: const Text('Указать'),
            ),
            if (finishedAt != null)
              TextButton(
                onPressed: () => onChanged(startedAt, null),
                child: const Text('Убрать'),
              ),
          ],
        ),
        if (spent != null)
          Text(
            wrong
                ? 'Окончание раньше начала — исправьте время'
                : 'Затрачено: ${durationLabel(spent)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: wrong ? Theme.of(context).colorScheme.error : null,
            ),
          )
        else if (startedAt != null &&
            !DateTime.parse(startedAt!).isAfter(DateTime.now()))
          Text(
            'В работе: ${durationLabel(DateTime.now().difference(DateTime.parse(startedAt!)))}',
          ),
        const Text(
          'При отметке «выполнено» время окончания ставится автоматически.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String text, {
  String action = 'Продолжить',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
List<DropdownMenuItem<String>> projectItems(
  ProjectTree tree, {
  Set<String> exclude = const {},
}) => [
  for (final e in tree.flatten())
    if (!exclude.contains(e.project['id']))
      DropdownMenuItem<String>(
        value: e.project['id'],
        child: Padding(
          padding: EdgeInsets.only(left: 16.0 * e.depth),
          child: Text(
            '${e.depth > 0 ? '└ ' : ''}${e.project['name']}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
];
