import 'package:flutter_test/flutter_test.dart';
import 'package:project_reminders/pdf_export.dart';

void main() {
  test('pdf produces bytes', () async {
    final bytes = await tasksPdf([
      {'title': 'T', 'projectId': 'p', 'due': '2026-11-30', 'done': false, 'estimate': 60},
    ]);
    expect(bytes.length, greaterThan(100));
  });
}