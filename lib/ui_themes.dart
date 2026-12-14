/// Темы интерфейса: палитры + ThemeData (почтовый стиль).
library;

import 'package:flutter/material.dart';

const uiThemes = <String, String>{
  'graphite': 'Графит',
  'light': 'Светлая',
  'midnight': 'Полночь',
  'forest': 'Хвоя',
  'sepia': 'Сепия',
  'contrast': 'Контраст',
};

class UiPalette {
  final Color bg, side, surface, surface2, line, ink, ink2, ink3, acc;
  final Brightness brightness;
  const UiPalette(this.bg, this.side, this.surface, this.surface2, this.line,
      this.ink, this.ink2, this.ink3, this.acc, this.brightness);
}

const palettes = <String, UiPalette>{
  'graphite': UiPalette(Color(0xFF16181D), Color(0xFF1B1E24), Color(0xFF20242B), Color(0xFF262B33), Color(0xFF2E343D), Color(0xFFE8EAED), Color(0xFFAEB6BF), Color(0xFF7D8590), Color(0xFF3D8BFD), Brightness.dark),
  'light': UiPalette(Color(0xFFF5F6F8), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFF2F4F7), Color(0xFFD8DCE2), Color(0xFF1C2126), Color(0xFF4A5560), Color(0xFF7B8794), Color(0xFF2F6FEB), Brightness.light),
  'midnight': UiPalette(Color(0xFF0B1020), Color(0xFF0E1526), Color(0xFF121A2E), Color(0xFF182238), Color(0xFF22304A), Color(0xFFE6ECF7), Color(0xFF9FB0C8), Color(0xFF6B7C96), Color(0xFF4C8DFF), Brightness.dark),
  'forest': UiPalette(Color(0xFF0D1512), Color(0xFF101A15), Color(0xFF142019), Color(0xFF1A2820), Color(0xFF24352B), Color(0xFFE8F5EF), Color(0xFFA8C5BA), Color(0xFF6F8F84), Color(0xFF34D399), Brightness.dark),
  'sepia': UiPalette(Color(0xFFF3ECE2), Color(0xFFFAF5EC), Color(0xFFFBF7F0), Color(0xFFF1E9DD), Color(0xFFD9CDBB), Color(0xFF33291D), Color(0xFF6B5B45), Color(0xFF97846A), Color(0xFFB45309), Brightness.light),
  'contrast': UiPalette(Color(0xFF000000), Color(0xFF0A0A0A), Color(0xFF111111), Color(0xFF1A1A1A), Color(0xFF3A3A3A), Color(0xFFFFFFFF), Color(0xFFDDDDDD), Color(0xFFAAAAAA), Color(0xFFFFD400), Brightness.dark),
};

ThemeData _buildUiThemeUncached(String id, Color accent) {
  final p = palettes[id] ?? palettes['graphite']!;
  final onAcc = accent.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: accent,
    onPrimary: onAcc,
    secondary: accent,
    onSecondary: onAcc,
    error: const Color(0xFFEF5350),
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.ink,
    surfaceContainer: p.side,
    surfaceContainerHigh: p.surface2,
    surfaceContainerHighest: p.surface2,
    outline: p.line,
    outlineVariant: p.line,
    inverseSurface: p.ink,
    onInverseSurface: p.bg,
  );
  final typo = Typography.material2021(platform: TargetPlatform.android);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    dividerColor: p.line,
    appBarTheme: AppBarTheme(backgroundColor: p.side, foregroundColor: p.ink, elevation: 0),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.side,
      indicatorColor: accent.withValues(alpha: .16),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface2,
      labelStyle: TextStyle(color: p.ink3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: accent, width: 1.4)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surface2,
      contentTextStyle: TextStyle(color: p.ink),
      actionTextColor: accent,
      behavior: SnackBarBehavior.floating,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: onAcc,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      titleTextStyle: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w700),
    ),
    listTileTheme: ListTileThemeData(iconColor: p.ink2, textColor: p.ink),
    chipTheme: ChipThemeData(backgroundColor: p.surface2, labelStyle: TextStyle(color: p.ink2), side: BorderSide(color: p.line)),
    scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStatePropertyAll(p.line), thickness: const WidgetStatePropertyAll(8)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    textTheme: (p.brightness == Brightness.dark ? typo.white : typo.black).apply(bodyColor: p.ink, displayColor: p.ink),
  );
}

final Map<String, ThemeData> _themeCache = {};
ThemeData buildUiTheme(String id, Color accent) {
  final key = '$id|${accent.value}';
  return _themeCache.putIfAbsent(key, () => _buildUiThemeUncached(id, accent));
}
