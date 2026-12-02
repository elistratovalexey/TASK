/// Первый запуск: короткое знакомство с возможностями.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool needsOnboarding(SharedPreferences prefs) => !(prefs.getBool('onboarded') ?? false);

class OnboardingPage extends StatefulWidget {
  final SharedPreferences prefs;
  const OnboardingPage({super.key, required this.prefs});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final ctl = PageController();
  int page = 0;
  static const _pages = [
    ('Задачи и проекты', 'Дерево проектов, сроки, напоминания, чек-листы и вложения.'),
    ('Планирование', 'Календарь занятости, шкала дня и авто-перенос сроков.'),
    ('Синхронизация', 'Облако Mail или Google Диск; обмен между устройствами.'),
    ('Покупки и знания', 'Списки покупок и база знаний с рисованием и тегами.'),
  ];
  Future<void> finish() async {
    await widget.prefs.setBool('onboarded', true);
    if (mounted) Navigator.pop(context);
  }
  @override
  void dispose() { ctl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        body: PageView.builder(
          controller: ctl,
          itemCount: _pages.length,
          onPageChanged: (i) => setState(() => page = i),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_pages[i].$1, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(_pages[i].$2, textAlign: TextAlign.center),
            ]),
          ),
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: page == _pages.length - 1 ? finish : () => ctl.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
            child: Text(page == _pages.length - 1 ? 'Начать' : 'Далее'),
          ),
        ),
      );
}