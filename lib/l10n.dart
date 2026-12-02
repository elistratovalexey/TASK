/// Минимальная локализация RU/EN с делегатом.
library;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);
  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  static const _ru = {
    'appTitle': 'Мои проекты', 'tasks': 'Задачи', 'knowledge': 'База знаний',
    'shopping': 'Покупки', 'settings': 'Настройки', 'search': 'Поиск по задачам и заметкам',
    'newTask': 'Задача', 'sync': 'Синхронизировать', 'done': 'Выполнена', 'active': 'Активна',
  };
  static const _en = {
    'appTitle': 'My Projects', 'tasks': 'Tasks', 'knowledge': 'Knowledge',
    'shopping': 'Shopping', 'settings': 'Settings', 'search': 'Search tasks and notes',
    'newTask': 'Task', 'sync': 'Sync now', 'done': 'Done', 'active': 'Active',
  };

  String t(String key) => (locale.languageCode == 'en' ? _en : _ru)[key] ?? key;

  static const delegate = _Delegate();
}

class _Delegate extends LocalizationsDelegate<AppLocalizations> {
  const _Delegate();
  @override
  bool isSupported(Locale locale) => ['ru', 'en'].contains(locale.languageCode);
  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));
  @override
  bool shouldReload(_Delegate old) => false;
}