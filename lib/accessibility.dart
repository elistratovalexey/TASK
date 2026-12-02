/// Масштаб шрифта поверх системного.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

double fontScale(SharedPreferences prefs) => prefs.getDouble('font_scale') ?? 1.0;

Widget scaleWrapper(BuildContext context, Widget? child, SharedPreferences prefs) {
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(textScaler: TextScaler.linear(fontScale(prefs))),
    child: child!,
  );
}