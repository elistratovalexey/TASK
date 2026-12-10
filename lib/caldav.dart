/// Минимальный CalDAV-клиент для календаря Mail (calendar.mail.ru).
library;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class CalDavClient {
  final String user;
  final String pass;
  final String base;
  CalDavClient(this.user, this.pass, {this.base = 'https://calendar.mail.ru'});

  Map<String, String> get _h => {
        'Authorization': 'Basic ${base64.encode(utf8.encode('$user:$pass'))}',
        'Content-Type': 'application/xml; charset=utf-8',
      };
  Uri _u(String href) =>
      href.startsWith('http') ? Uri.parse(href) : Uri.parse('$base$href');

  Future<XmlDocument> _propfind(String href, String body, {String depth = '0'}) async {
    final req = http.Request('PROPFIND', _u(href))
      ..headers.addAll({..._h, 'Depth': depth})
      ..body = body;
    final res = await req.send();
    final text = await res.stream.bytesToString();
    if (res.statusCode >= 400) {
      throw StateError('CalDAV ${res.statusCode}: ${text.substring(0, text.length.clamp(0, 200))}');
    }
    return XmlDocument.parse(text);
  }

  static const _principalBody =
      '<?xml version="1.0"?><d:propfind xmlns:d="DAV:"><d:prop><d:current-user-principal/></d:prop></d:propfind>';
  static const _homeBody =
      '<?xml version="1.0"?><d:propfind xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav"><d:prop><c:calendar-home-set/></d:prop></d:propfind>';
  static const _listBody =
      '<?xml version="1.0"?><d:propfind xmlns:d="DAV:"><d:prop><d:getetag/><d:resourcetype/></d:prop></d:propfind>';

  Iterable<XmlElement> _els(XmlNode n, String local) =>
      n.descendants.whereType<XmlElement>().where((e) => e.name.local == local);

  String _hrefIn(XmlElement e) {
    final h = _els(e, 'href');
    return (h.isEmpty ? e.innerText : h.first.innerText).trim();
  }

  String _firstHref(XmlDocument d, String local) {
    final els = _els(d, local);
    if (els.isEmpty) throw StateError('CalDAV: ответ не содержит $local');
    return _hrefIn(els.first);
  }

  /// Находит (или создаёт) календарь «Мои проекты».
  Future<String> discover() async {
    final principal = _firstHref(await _propfind('/', _principalBody), 'current-user-principal');
    final home = _firstHref(await _propfind(principal, _homeBody), 'calendar-home-set');
    final doc = await _propfind(home, _listBody, depth: '1');
    for (final r in _els(doc, 'response')) {
      final rt = _els(r, 'resourcetype');
      if (rt.isEmpty) continue;
      if (_els(rt.first, 'calendar').isNotEmpty) return _hrefIn(r);
    }
    final homeSlash = home.endsWith('/') ? home : '$home/';
    final href = '${homeSlash}moiproekty/';
    final req = http.Request('MKCALENDAR', _u(href))
      ..headers.addAll(_h)
      ..body = '<?xml version="1.0"?><c:mkcalendar xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav">'
          '<d:set><d:prop><d:displayname>Мои проекты</d:displayname></d:prop></d:set></c:mkcalendar>';
    final res = await req.send();
    await res.stream.drain();
    if (res.statusCode >= 400 && res.statusCode != 405) {
      throw StateError('MKCALENDAR ${res.statusCode}');
    }
    return href;
  }

  /// href → etag для всех .ics в календаре.
  Future<Map<String, String>> list(String cal) async {
    final doc = await _propfind(cal, _listBody, depth: '1');
    final out = <String, String>{};
    for (final r in _els(doc, 'response')) {
      final href = _hrefIn(r);
      if (!href.endsWith('.ics')) continue;
      final et = _els(r, 'getetag');
      out[href] = et.isEmpty ? '' : et.first.innerText;
    }
    return out;
  }

  Future<String?> put(String href, String ics) async {
    final r = await http.put(_u(href),
        headers: {..._h, 'Content-Type': 'text/calendar; charset=utf-8'}, body: ics);
    if (r.statusCode >= 400) throw StateError('PUT ${r.statusCode}: ${r.body}');
    return r.headers['etag'];
  }

  Future<void> delete(String href) async {
    final r = await http.delete(_u(href), headers: _h);
    if (r.statusCode >= 400 && r.statusCode != 404) throw StateError('DELETE ${r.statusCode}');
  }
}
