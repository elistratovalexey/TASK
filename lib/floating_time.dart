/// Плавающее время: час-минута фиксированы в любом часовом поясе.
library;

DateTime? floatingInstant(Map task, DateTime day) {
  if (task['floating'] != true) return null;
  final wall = task['dueWall'] as String?;
  if (wall == null || !RegExp(r'^\d{2}:\d{2}$').hasMatch(wall)) return null;
  final h = int.parse(wall.substring(0, 2));
  final m = int.parse(wall.substring(3, 5));
  return DateTime(day.year, day.month, day.day, h, m).toUtc();
}