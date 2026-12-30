import 'package:material_ui/material_ui.dart';

const _nukaColor = Color(0xFF9A6B1F);
const _leafColor = Color(0xFF4C7A34);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: _nukaColor,
    tertiary: brightness == Brightness.light
        ? _leafColor
        : const Color(0xFFA6D388),
    onTertiary: brightness == Brightness.light
        ? Colors.white
        : const Color(0xFF17330A),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: scheme.surfaceContainer,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
