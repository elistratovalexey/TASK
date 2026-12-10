/// Выгрузка всех задач в календарь почты: .ics письмом на настроенный ящик Mail.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'package:enough_mail/enough_mail.dart';
import 'calendar_sync.dart';
import 'cloud.dart';
import 'controller.dart';

extension CalendarMail on AppController {
  Future<String> sendIcsToMail({String? to}) async {
    var recipient = to ?? prefs.getString('intake_user') ?? prefs.getString('export_to') ?? '';
    if (recipient.isEmpty) {
      final s = (prefs.getString('intake_senders') ?? '')
          .split(RegExp(r'[\s,;]+'))
          .where((e) => e.contains('@'));
      recipient = s.isEmpty ? '' : s.first;
    }
    if (recipient.isEmpty) recipient = await vault.read(key: 'mail_email') ?? '';
    if (recipient.isEmpty) {
      throw StateError('Не указан получатель: заполните «Разрешённые отправители» в «Задачи из почты».');
    }
    final host = prefs.getString('smtp_host') ??
        (prefs.getString('intake_host') ?? 'imap.mail.ru').replaceFirst('imap.', 'smtp.');
    final port = prefs.getInt('smtp_port') ?? 465;
    final user = prefs.getString('smtp_user') ??
        prefs.getString('intake_user') ??
        await vault.read(key: 'mail_email') ?? '';
    final pass = await vault.read(key: 'smtp_password') ??
        await vault.read(key: 'intake_password') ??
        await vault.read(key: 'mail_password') ?? '';
    if (user.isEmpty || pass.isEmpty) {
      throw StateError('Нет SMTP-ящика или пароля внешнего приложения.');
    }
    final ics = exportIcs(data.visible('task'));
    final b = MessageBuilder()
      ..from = [MailAddress('', user)]
      ..to = [MailAddress('', recipient)]
      ..subject = 'Календарь «Мои проекты»: все задачи (.ics)'
      ..addTextHtml(
          'Во вложении moi-proekty.ics со всеми задачами. Откройте письмо в почте Mail '
          'и добавьте события в календарь (или импортируйте файл в календарь Mail).');
    b.addBinary(Uint8List.fromList(utf8.encode(ics)),
        MediaType.guessFromFileExtension('ics'), filename: 'moi-proekty.ics');
    final msg = b.buildMimeMessage();
    final client = SmtpClient(host);
    try {
      await client.connectToServer(host, port, isSecure: port == 465);
      await client.ehlo();
      await client.authenticate(user, pass);
      final r = await client.sendMessage(msg);
      if (!r.isOkStatus) throw StateError('SMTP: $r');
    } finally {
      try { await client.disconnect(); } catch (_) {}
    }
    return 'Календарь (.ics) отправлен на $recipient. Откройте письмо в почте Mail и добавьте события в календарь.';
  }
}
