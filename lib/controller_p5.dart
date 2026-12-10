/// P5: проверка и загрузка обновлений из GitHub Releases.
library;

import 'dart:io';
import 'controller.dart';
import 'github_updates.dart';
import 'updates.dart';

extension ControllerP5 on AppController {
  Future<UpdateManifest?> checkGitHubUpdate() => GitHubUpdates.latest();

  Future<File> downloadGitHubUpdate(UpdateManifest m) async {
    final dir = Directory('${files.directory.path}/updates');
    await dir.create(recursive: true);
    return GitHubUpdates.download(m, platformKey, dir);
  }
}
