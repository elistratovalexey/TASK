import io, sys

p = 'lib/main.dart'
s = io.open(p, encoding='utf-8').read()

EDITS = []  # (маркер_уже_есть, старый_якорь, новый_текст)

EDITS.append((
    "import 'quick_add.dart';",
    "import 'storage.dart';\n",
    "import 'storage.dart';\nimport 'quick_add.dart';\nimport 'command_palette.dart';\nimport 'focus_timer.dart';\nimport 'today_review.dart';\nimport 'kanban.dart';\nimport 'task_status.dart';\nimport 'habits_page.dart';\nimport 'eisenhower.dart';\nimport 'ics_import_page.dart';\nimport 'weekly_review.dart';\nimport 'widget_sync.dart';\nimport 'calendar_sync_page.dart';\n",
))
EDITS.append((
    "import 'package:hotkey_manager/hotkey_manager.dart';",
    "import 'package:shared_preferences/shared_preferences.dart';\n",
    "import 'package:shared_preferences/shared_preferences.dart';\nimport 'package:flutter/services.dart';\nimport 'package:hotkey_manager/hotkey_manager.dart';\n",
))
EDITS.append((
    "hotKeyManager.register",
    "  @override\n  void initState() {\n    super.initState();\n    WidgetsBinding.instance.addObserver(this);\n  }",
    """  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isWindows) {
      hotKeyManager.register(HotKey(key: LogicalKeyboardKey.keyK, modifiers: [HotKeyModifier.control]), keyDownHandler: (_) => _palette());
      hotKeyManager.register(HotKey(key: LogicalKeyboardKey.keyN, modifiers: [HotKeyModifier.control, HotKeyModifier.alt]), keyDownHandler: (_) => _quickAdd());
    }
    if (Platform.isAndroid) {
      c.addListener(() => WidgetSync.update(c));
      WidgetSync.update(c);
    }
  }""",
))
EDITS.append((
    "void _quickAdd()",
    "  @override\n  Widget build(BuildContext context) {\n    final projects = c.data.visible('project');",
    """  void _quickAdd() => showDialog(context: context, builder: (_) => QuickAddDialog(controller: c));

  void _palette() => showDialog(
        context: context,
        builder: (_) => CommandPalette(
          controller: c,
          onQuickAdd: _quickAdd,
          onFeatures: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FeaturesPage(controller: c))),
          onSettings: settings,
          onSync: sync,
          onOpenTask: edit,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final projects = c.data.visible('project');""",
))
EDITS.append((
    "tooltip: 'Быстрая задача'",
    "          IconButton(\n            tooltip: 'Настройки',",
    """          IconButton(
            tooltip: 'Быстрая задача (Ctrl+Alt+N)',
            onPressed: !c.ready ? null : _quickAdd,
            icon: const Icon(Icons.bolt),
          ),
          IconButton(
            tooltip: 'Командная палитра (Ctrl+K)',
            onPressed: !c.ready ? null : _palette,
            icon: const Icon(Icons.keyboard_command_key),
          ),
          IconButton(
            tooltip: 'Обзор дня',
            onPressed: !c.ready ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => TodayReviewPage(controller: c))),
            icon: const Icon(Icons.today),
          ),
          IconButton(
            tooltip: 'Kanban',
            onPressed: !c.ready ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => KanbanPage(controller: c, onOpen: edit))),
            icon: const Icon(Icons.view_kanban),
          ),
          IconButton(
            tooltip: 'Настройки',""",
))
EDITS.append((
    "tooltip: 'Фокус-таймер'",
    "                                              IconButton(\n                                                tooltip: 'Удалить задачу',",
    """                                              IconButton(
                                                tooltip: 'Фокус-таймер',
                                                onPressed: c.busy || conflict
                                                    ? null
                                                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => FocusTimerPage(controller: c, task: t))),
                                                icon: const Icon(Icons.timer_outlined),
                                              ),
                                              IconButton(
                                                tooltip: 'Удалить задачу',""",
))
EDITS.append((
    "'Жду ответа: ${t['waitingFor']",
    "                                              if (workLabel(t) != null)\n                                                workLabel(t)!,",
    """                                              if (t['waiting'] == true)
                                                'Жду ответа: ${t['waitingFor'] ?? '—'}',
                                              if (t['mit'] == true) '★ Главная задача дня',
                                              if (workLabel(t) != null)
                                                workLabel(t)!,""",
))
EDITS.append((
    "late bool waiting =",
    "  late bool timeline = widget.old?['timeline'] != false;",
    """  late bool timeline = widget.old?['timeline'] != false;
  late bool waiting = widget.old?['waiting'] == true;
  late bool habit = widget.old?['habit'] == true;
  late final waitingFor = TextEditingController(text: widget.old?['waitingFor'] ?? '');""",
))
EDITS.append((
    "waitingFor.dispose();",
    "    reason.dispose();\n    super.dispose();",
    "    reason.dispose();\n    waitingFor.dispose();\n    super.dispose();",
))
EDITS.append((
    "'waiting': waiting,",
    "        'checklist': checklist,",
    """        'waiting': waiting,
        'waitingFor': waitingFor.text.trim().isEmpty ? null : waitingFor.text.trim(),
        'habit': habit,
        'checklist': checklist,""",
))
EDITS.append((
    "Жду ответа (делегировано)",
    "                'Если снять, задача не попадает в шкалу дня, загрузку '\n                'календаря и планирование',\n              ),\n            ),",
    """                'Если снять, задача не попадает в шкалу дня, загрузку '
                'календаря и планирование',
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: waiting,
              onChanged: (v) => setState(() => waiting = v!),
              title: const Text('Жду ответа (делегировано)'),
            ),
            if (waiting)
              TextField(controller: waitingFor, decoration: const InputDecoration(labelText: 'От кого жду ответа')),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: habit,
              onChanged: (v) => setState(() { habit = v!; if (v) repeat = 'daily'; }),
              title: const Text('Привычка (ежедневная отметка)'),
            ),""",
))
EDITS.append((
    "value: 'habits'",
    """          PopupMenuButton<String>(
            tooltip: 'Ещё',
            enabled: c.ready,
            onSelected: (v) => showDialog<void>(
              context: context,
              builder: (_) => v == 'excel'
                  ? ExportDialog(controller: c)
                  : UpdateDialog(controller: c),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'excel',
                child: ListTile(
                  leading: Icon(Icons.table_view_outlined),
                  title: Text('Задачи в Excel на почту'),
                ),
              ),
              PopupMenuItem(
                value: 'update',
                child: ListTile(
                  leading: Icon(Icons.system_update_outlined),
                  title: Text('Проверить обновление'),
                ),
              ),
            ],
          ),""",
    """          PopupMenuButton<String>(
            tooltip: 'Ещё',
            enabled: c.ready,
            onSelected: (v) {
              if (v == 'excel' || v == 'update') {
                showDialog<void>(context: context, builder: (_) => v == 'excel' ? ExportDialog(controller: c) : UpdateDialog(controller: c));
              } else if (v == 'habits') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => HabitsPage(controller: c)));
              } else if (v == 'matrix') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => MatrixPage(controller: c, onOpen: edit)));
              } else if (v == 'ics') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => IcsImportPage(controller: c)));
              } else if (v == 'weekly') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => WeeklyReviewPage(controller: c)));
              } else if (v == 'calendar') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => CalendarSyncPage(controller: c)));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'excel', child: ListTile(leading: Icon(Icons.table_view_outlined), title: Text('Задачи в Excel на почту'))),
              PopupMenuItem(value: 'update', child: ListTile(leading: Icon(Icons.system_update_outlined), title: Text('Проверить обновление'))),
              PopupMenuItem(value: 'habits', child: ListTile(leading: Icon(Icons.local_fire_department_outlined), title: Text('Привычки'))),
              PopupMenuItem(value: 'matrix', child: ListTile(leading: Icon(Icons.grid_view_outlined), title: Text('Матрица Эйзенхауэра'))),
              PopupMenuItem(value: 'ics', child: ListTile(leading: Icon(Icons.event_outlined), title: Text('Импорт календаря (.ics)'))),
              PopupMenuItem(value: 'weekly', child: ListTile(leading: Icon(Icons.insights_outlined), title: Text('Недельный обзор'))),
              PopupMenuItem(value: 'calendar', child: ListTile(leading: Icon(Icons.calendar_month_outlined), title: Text('Календарь (.ics)'))),
            ],
          ),""",
))

for marker, old, new in EDITS:
    if marker in s:
        print('SKIP (уже есть):', marker)
        continue
    n = s.count(old)
    if n != 1:
        sys.exit('ANCHOR NOT UNIQUE (%d): %r' % (n, old[:70]))
    s = s.replace(old, new)

io.open(p, 'w', encoding='utf-8').write(s)
print('main.dart patched OK')