/// Windows-оболочка: трей, автозапуск, горячая клавиша, закрытие в трей.
/// Каждый subsystem изолирован: его недоступность не ломает запуск приложения.
library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class DesktopShell with TrayListener, WindowListener {
  final SharedPreferences prefs;
  final void Function() onSync;
  final void Function() onExit;
  DesktopShell(this.prefs, {required this.onSync, required this.onExit});

  bool get minimizeToTray => prefs.getBool('minimize_to_tray') ?? true;

  Future<void> init() async {
    try {
      await windowManager.ensureInitialized();
      const opts = WindowOptions(size: Size(1100, 760), center: true, title: 'Мои проекты');
      await windowManager.waitUntilReadyToShow(opts, () async {
        await windowManager.show();
        await windowManager.focus();
      });
      await windowManager.setPreventClose(true);
      windowManager.addListener(this);
    } catch (e) {
      debugPrint('window_manager недоступен: $e');
    }

    try {
      await trayManager.setIcon(_iconPath());
      await trayManager.setContextMenu(Menu(items: [
        MenuItem(key: 'show', label: 'Показать'),
        MenuItem(key: 'sync', label: 'Синхронизировать'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: 'Выход'),
      ]));
      trayManager.addListener(this);
    } catch (e) {
      debugPrint('tray_manager недоступен: $e');
    }

    try {
      await hotKeyManager.register(
        HotKey(key: LogicalKeyboardKey.keyT, modifiers: [HotKeyModifier.control, HotKeyModifier.alt]),
        keyDownHandler: (_) => _toggle(),
      );
    } catch (e) {
      debugPrint('hotkey_manager недоступен: $e');
    }

    if (prefs.getBool('autostart') ?? false) {
      try {
        await launchAtStartup.enable();
      } catch (e) {
        debugPrint('Автозапуск недоступен: $e');
      }
    }
  }

  String _iconPath() {
    final exe = p.dirname(Platform.resolvedExecutable);
    final candidates = [
      p.join(exe, 'data', 'flutter_assets', 'windows', 'runner', 'resources', 'app_icon.ico'),
      p.join(exe, 'windows', 'runner', 'resources', 'app_icon.ico'),
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return candidates.first;
  }

  Future<void> _toggle() async {
    try {
      if (await windowManager.isVisible()) {
        await windowManager.hide();
      } else {
        await windowManager.show();
        await windowManager.focus();
      }
    } catch (e) {
      debugPrint('toggle недоступен: $e');
    }
  }

  @override
  void onWindowClose() async {
    try {
      if (minimizeToTray) {
        await windowManager.hide();
      } else {
        await windowManager.destroy();
        onExit();
      }
    } catch (e) {
      onExit();
    }
  }

  @override
  void onTrayIconMouseDown() {
    windowManager.show();
    windowManager.focus();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        windowManager.show();
        windowManager.focus();
        break;
      case 'sync':
        onSync();
        break;
      case 'exit':
        windowManager.destroy();
        onExit();
        break;
    }
  }
}