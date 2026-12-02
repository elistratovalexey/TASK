# patch_main.py — запускается из корня проекта: python patch_main.py
import io, sys
p = 'lib/main.dart'
s = io.open(p, encoding='utf-8').read()

R = []
R.append(("import 'storage.dart';\n",
"import 'storage.dart';\nimport 'background_sync.dart';\nimport 'controller_p1.dart';\nimport 'desktop_shell.dart';\nimport 'search.dart';\nimport 'search_store.dart';\nimport 'shortcuts.dart';\nimport 'single_instance.dart';\nimport 'package:workmanager/workmanager.dart';\nimport 'package:window_manager/window_manager.dart';\nimport 'package:launch_at_startup/launch_at_startup.dart';\n"))

R.append(("const colors = <String, Color>{",
"String? pendingShortcut;\n\nconst colors = <String, Color>{"))

R.append(("    await c.load();\n    runApp(TaskApplication(controller: c));",
"""    await c.load();
    if (Platform.isWindows) {
      final si = await SingleInstance.acquire(47123, () {
        windowManager.show();
        windowManager.focus();
      });
      if (si == null) exit(0);
      await DesktopShell(c.prefs, onSync: () => c.sync(), onExit: () => exit(0)).init();
    }
    if (Platform.isAndroid) {
      await Workmanager().initialize(syncCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        'pr_sync', kSyncTask,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingWorkPolicy.keep,
      );
      await AppShortcuts.init((t) => pendingShortcut = t);
    }
    runApp(TaskApplication(controller: c));"""))

R.append(("    WidgetsBinding.instance.addObserver(this);\n  }",
"""    WidgetsBinding.instance.addObserver(this);
    final s = pendingShortcut;
    pendingShortcut = null;
    if (s != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (s == AppShortcuts.newTask) edit();
        else if (s == AppShortcuts.shopping) setState(() => tab = 2);
        else if (s == AppShortcuts.calendar) planning();
      });
    }
  }"""))

R.append(("  String personId = '';\n  int tab = 0;",
"  String personId = '';\n  Set<String>? searchIds;\n  int tab = 0;"))

R.append(("      if (!c.busy) {\n        c.run(() async {\n          await c.schedule();\n        });\n      }\n      if (c.autoSync) c.sync(silent: true);",
"""      if (!c.busy) {
        c.run(() async {
          await c.schedule();
          await c.applyPendingNotificationActions();
          await c.autoApplySuggestions();
        });
      }
      if (c.autoSync) c.sync(silent: true);"""))

R.append(("          if (!'${t['title']} ${t['notes']} ${involvedNames(c.data, t).join(' ')}'\n              .toLowerCase()\n              .contains(query.toLowerCase())) {\n            return false;\n          }",
"          if (searchIds != null && !searchIds.contains(t['id'])) return false;"))

R.append(("                    Padding(\n                      padding: const EdgeInsets.symmetric(horizontal: 12),\n                      child: TextField(\n                        decoration: const InputDecoration(\n                          hintText: 'Поиск по задачам и заметкам',\n                          prefixIcon: Icon(Icons.search),\n                        ),\n                        onChanged: (v) => setState(() => query = v),\n                      ),\n                    ),",
"""                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: SearchPanel(
                        index: SearchIndex.build(c.data.visible('task') + c.data.visible('note')),
                        store: SavedSearchStore(c.prefs),
                        onResults: (r) => setState(() => searchIds = r.map((e) => e['id'] as String).toSet()),
                      ),
                    ),"""))

R.append(("  late bool autoSync = c.autoSync;\n  late int interval = c.syncInterval;",
"  late bool autoSync = c.autoSync;\n  late int interval = c.syncInterval;\n  late bool autostart = c.prefs.getBool('autostart') ?? false;\n  late bool tray = c.prefs.getBool('minimize_to_tray') ?? true;\n  late bool autoApply = c.prefs.getBool('auto_apply_suggestions') ?? false;"))

R.append(("      if (!await c.prefs.setBool('windows_msix_confirmed', msix) ||",
"""      await c.prefs.setBool('autostart', autostart);
      await c.prefs.setBool('minimize_to_tray', tray);
      await c.prefs.setBool('auto_apply_suggestions', autoApply);
      if (Platform.isWindows) {
        if (autostart) { await launchAtStartup.enable(); } else { await launchAtStartup.disable(); }
      }
      if (!await c.prefs.setBool('windows_msix_confirmed', msix) ||"""))

R.append(("              _heading('Резервные копии'),",
"""              _heading('Система и планирование'),
              if (Platform.isWindows) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Запускать вместе с Windows'),
                  value: autostart,
                  onChanged: c.busy ? null : (v) => setState(() => autostart = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Сворачивать в трей при закрытии'),
                  value: tray,
                  onChanged: c.busy ? null : (v) => setState(() => tray = v),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Авто-перенос сроков по плану'),
                subtitle: const Text('Применять предложения планировщика автоматически'),
                value: autoApply,
                onChanged: c.busy ? null : (v) => setState(() => autoApply = v),
              ),
              _heading('Резервные копии'),"""))

for old, new in R:
    n = s.count(old)
    if n != 1:
        sys.exit('ANCHOR NOT UNIQUE (%d): %r' % (n, old[:60]))
    s = s.replace(old, new)
io.open(p, 'w', encoding='utf-8').write(s)
print('main.dart patched OK')