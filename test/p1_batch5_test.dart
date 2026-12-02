import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_reminders/l10n.dart';
import 'package:project_reminders/onboarding.dart';
import 'package:project_reminders/accessibility.dart';
import 'package:project_reminders/floating_time.dart';
import 'package:project_reminders/pdf_export.dart';

void main() {
  test('l10n ru/en', () {
    expect(AppLocalizations(const Locale('ru')).t('tasks'), 'Задачи');
    expect(AppLocalizations(const Locale('en')).t('tasks'), 'Tasks');
  });
  test('onboarding flag', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(needsOnboarding(p), true);
    await p.setBool('onboarded', true);
    expect(needsOnboarding(p), false);
  });
  test('font scale', () async {
    SharedPreferences.setMockInitialValues({'font_scale': 1.3});
    expect(fontScale(await SharedPreferences.getInstance()), 1.3);
  });
  test('floating instant', () {
    final t = {'floating': true, 'dueWall': '10:00'};
    final inst = floatingInstant(t, DateTime(2026, 11, 29));
    expect(inst!.toLocal().hour, 10);
    expect(floatingInstant({'floating': false}, DateTime(2026, 11, 29)), null);
  });
  test('pdf produces bytes', () async {
    final bytes = await tasksPdf([{'title': 'T', 'projectId': 'p', 'due': '2026-11-30', 'done': false, 'estimate': 60}]);
    expect(bytes.length, greaterThan(100));
  });
}