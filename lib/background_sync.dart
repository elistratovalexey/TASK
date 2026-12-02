/// Headless-обмен для WorkManager (Android). Если приложение открыто
/// (instance.lock занят) — пропускаем: синхронизирует само приложение.
library;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'attachments.dart';
import 'cloud.dart';
import 'domain.dart';
import 'storage.dart';

const kSyncTask = 'periodic_sync';

Future<bool> runHeadlessSync() async {
  final prefs = await SharedPreferences.getInstance();
  final provider = prefs.getString('provider') ?? 'none';
  if (provider == 'none') return true;
  Repository repo;
  try {
    repo = await Repository.open();
  } on StateError {
    return true; // приложение работает — его таймеры синхронизируют сами
  }
  try {
    final device = prefs.getString('device_id_v2') ?? uuid.v4();
    await prefs.setString('device_id_v2', device);
    var data = await repo.load(prefs);
    CloudStore store;
    if (provider == 'mail') {
      final email = await vault.read(key: 'mail_email');
      final password = await vault.read(key: 'mail_password');
      if (email == null || password == null) return true;
      store = MailStore(email, password);
    } else {
      final auth = GoogleAuth(
        desktopClient: prefs.getString('google_desktop_client') ?? '',
        androidServerClient: prefs.getString('google_android_server_client') ?? '',
      );
      store = DriveStore(await auth.token(interactive: false));
    }
    try {
      final ids = await store.list();
      var remote = Dataset();
      for (final id in ids) { remote = remote.merge(await store.read(id)); }
      final remoteEncoded = remote.encode();
      final merged = data.merge(remote);
      if (merged.encode() != data.encode()) { await repo.save(merged); data = merged; }
      final snapshot = data.copy();
      final files = AttachmentStore(repo.directory);
      final uploaded = (prefs.getStringList('uploaded_blobs_$provider') ?? []).toSet();
      for (final a in AttachmentStore.referenced(snapshot)) {
        if (uploaded.contains(a['sha256']) || !await files.available(a)) continue;
        try {
          if (!await store.hasBlob(a['sha256'])) await store.putBlob(a['sha256'], files.file(a));
          uploaded.add(a['sha256']);
          await prefs.setStringList('uploaded_blobs_$provider', uploaded.toList());
        } catch (_) {}
      }
      if (!(ids.length == 1 && remoteEncoded == snapshot.encode())) {
        await store.upload(snapshot);
        for (final id in ids) { await store.delete(id); }
      }
      await prefs.setString('last_sync_$provider', DateTime.now().toLocal().toString().split('.').first);
      return true;
    } finally {
      store.close();
    }
  } catch (_) {
    return false; // WorkManager повторит later
  } finally {
    await repo.close();
  }
}

@pragma('vm:entry-point')
void syncCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == kSyncTask) return runHeadlessSync();
    return true;
  });
}