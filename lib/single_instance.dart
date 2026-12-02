/// Второй запуск сигналит первому (фокус окна) и завершается.
library;

import 'dart:io';

class SingleInstance {
  final ServerSocket _server;
  SingleInstance._(this._server);

  /// null = уже запущено (мы вторые, сигнал отправлен, надо exit).
  static Future<SingleInstance?> acquire(int port, void Function() onSecondLaunch) async {
    try {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
      final inst = SingleInstance._(s);
      s.listen((sock) { sock.destroy(); onSecondLaunch(); });
      return inst;
    } on SocketException {
      try {
        final c = await Socket.connect(InternetAddress.loopbackIPv4, port);
        c.destroy();
      } catch (_) {}
      return null;
    }
  }

  Future<void> release() => _server.close();
}