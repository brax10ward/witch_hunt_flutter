import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The colours of the game: paper and ink by day, black card and candlelight
/// by night.
abstract final class Salem {
  static const Color ink = Color(0xFF1E1610);
  static const Color fadedInk = Color(0xFF6B5638);
  static const Color parchment = Color(0xFFE4D2A8);

  /// How the top of a page of parchment looks, for the status bar above it.
  static const Color parchmentEdge = Color(0xFFA08458);
  static const Color slip = Color(0xFFF1E5C6);
  static const Color blood = Color(0xFF7C1D16);

  static const Color night = Color(0xFF0E0C0A);
  static const Color nightTile = Color(0xFF1D1814);
  static const Color bone = Color(0xFFE6D9BD);
  static const Color ember = Color(0xFFE09A3E);

  /// Bone, dimmed so that the screen doesn't light up faces in a dark room.
  static const Color dimBone = Color(0xFFB3A78E);
  static const Color faintBone = Color(0xFF6E6555);
  static const Color darkBlood = Color(0xFF5E1712);
  static const Color darkBrass = Color(0xFF4E3B16);

  static const SystemUiOverlayStyle nightStatusBar = SystemUiOverlayStyle(
    statusBarColor: night,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  );

  static const String text = 'Fell';
  static const String capitals = 'Fell SC';
  static const String display = 'Fell Double Pica';

  static final ThemeData day = _theme(
    const ColorScheme.light(
      primary: blood,
      onPrimary: slip,
      secondary: fadedInk,
      onSecondary: slip,
      surface: parchment,
      onSurface: ink,
      onSurfaceVariant: fadedInk,
      outline: fadedInk,
      error: blood,
      onError: slip,
    ),
  );

  static final ThemeData dark = _theme(
    const ColorScheme.dark(
      primary: ember,
      onPrimary: night,
      secondary: dimBone,
      onSecondary: night,
      surface: night,
      onSurface: dimBone,
      onSurfaceVariant: faintBone,
      outline: faintBone,
      error: ember,
      onError: night,
    ),
  );

  static ThemeData _theme(ColorScheme colors) {
    TextStyle style(String family, double size, {double height = 1.25}) =>
        TextStyle(
          fontFamily: family,
          fontSize: size,
          height: height,
          color: colors.onSurface,
        );

    return ThemeData(
      colorScheme: colors,
      fontFamily: text,
      scaffoldBackgroundColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
      textTheme: TextTheme(
        displayLarge: style(display, 58, height: 1),
        displayMedium: style(display, 44, height: 1.05),
        displaySmall: style(display, 34, height: 1.1),
        headlineMedium: style(capitals, 30),
        titleLarge: style(capitals, 24),
        titleMedium: style(capitals, 20),
        bodyLarge: style(text, 19),
        bodyMedium: style(text, 17),
        bodySmall: style(text, 15),
        labelLarge: style(capitals, 21),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          textStyle: const TextStyle(fontFamily: capitals, fontSize: 19),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        hintStyle: TextStyle(color: colors.onSurfaceVariant),
        errorStyle: TextStyle(color: colors.error, fontSize: 15),
      ),
    );
  }
}
