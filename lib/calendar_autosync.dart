/// Автосинхронизация задач с календарём Mail по CalDAV.
library;

import 'dart:convert';
import 'calendar_sync.dart';
import 'caldav.dart';
import 'cloud.dart';
import 'controller.dart';
import 'domain.dart';

extension CalendarAutoSync on AppController {
  Future<String> syncCalendarWithMail() async {
    final user = prefs.getString('caldav_user') ??
        prefs.getString('intake_user') ??
        await vault.read(key: 'mail_email') ?? '';
    final pass = await vault.read(key: 'caldav_password') ??
        await vault.read(key: 'intake_password') ??
        await vault.read(key: 'mail_password') ?? '';
    if (user.isEmpty || pass.isEmpty) {
      throw StateError('Нет логина/пароля календаря Mail (пароль приложения «Календарь»).');
    }
    final client = CalDavClient(user, pass);
    final cal = await client.discover();
    final remote = await client.list(cal);
    final etags = Map<String, String>.from(
        jsonDecode(prefs.getString('caldav_etags') ?? '{}') as Map);
    final tasks = data.visible('task').where((t) => t['due'] != null).toList();
    final live = <String>{};
    var put = 0, del = 0;
    for (final t in tasks) {
      final uid = 'task-${t['id']}';
      live.add(uid);
      final href = '$cal$uid.ics';
      if (remote.containsKey(href) && etags[uid] == remote[href]) continue;
      final et = await client.put(href, eventIcs(t));
      etags[uid] = et ?? remote[href] ?? '';
      put++;
    }
    for (final href in remote.keys.toList()) {
      final uid = href.split('/').last.replaceAll('.ics', '');
      if (uid.startsWith('task-') && !live.contains(uid)) {
        await client.delete(href);
        etags.remove(uid);
        del++;
      }
    }
    await prefs.setString('caldav_etags', jsonEncode(etags));
    return 'Календарь Mail синхронизирован: обновлено $put, удалено $del.';
  }
}
