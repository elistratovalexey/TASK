/// Excel-экспорт в изоляте, чтобы не блокировать UI.
library;

import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'domain.dart';
import 'export.dart';

class _Req {
  final Dataset data;
  final Set<String>? projects;
  final Set<String> statuses;
  _Req(this.data, this.projects, this.statuses);
}

Uint8List _build(_Req r) => buildXlsx(exportHeaders, exportRows(r.data, projects: r.projects, statuses: r.statuses));

Future<Uint8List> exportXlsxAsync(Dataset data, {Set<String>? projects, required Set<String> statuses}) =>
    compute(_build, _Req(data, projects, statuses));