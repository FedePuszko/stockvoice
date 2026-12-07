import 'package:material_ui/material_ui.dart';

/// Color base de la app. Todos los demás colores salen de este.
/// Para probar otra paleta, cambiá solo esta línea.
const _seed = Color(0xFF0B7A75);

/// Fondo del modo claro: un gris verdoso muy suave, para que las tarjetas
/// blancas se despeguen y la pantalla no se vea plana.
const _lightBackground = Color(0xFFE9F3F1);

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: brightness,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);

  // El modo oscuro queda con los colores del esquema, sin cambios.
  if (brightness == Brightness.dark) return base;

  // Modo claro: barra de color, fondo teñido, tarjetas con borde y sombra.
  return base.copyWith(
    scaffoldBackgroundColor: _lightBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: scheme.onPrimary,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shadowColor: scheme.primary.withValues(alpha: 0.25),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.12)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
      shape: const StadiumBorder(),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

/// Tema claro.
final lightTheme = _buildTheme(Brightness.light);

/// Tema oscuro.
final darkTheme = _buildTheme(Brightness.dark);
