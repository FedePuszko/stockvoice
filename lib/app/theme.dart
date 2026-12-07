import 'package:material_ui/material_ui.dart';

/// Color base de la app. Todos los demás colores salen de este.
/// Para probar otra paleta, cambiá solo esta línea.
const _seed = Color(0xFF0B7A75);

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: brightness,
  );
  return ThemeData(colorScheme: scheme, useMaterial3: true);
}

/// Tema claro.
final lightTheme = _buildTheme(Brightness.light);

/// Tema oscuro.
final darkTheme = _buildTheme(Brightness.dark);