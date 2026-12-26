import 'package:flutter/material.dart';

/// Thème MiniSouq : teal profond + or doux, fonds légèrement teintés (jamais
/// noir ou blanc pur), cartes arrondies. Deux palettes (clair / sombre) dont
/// les contrastes texte/fond ont été vérifiés (test/app_theme_test.dart).
class AppTheme {
  AppTheme._();

  // Police à empattement (Noto Serif sur Android) pour les titres.
  static const serif = 'serif';

  /// Teal profond de la marque : bandeaux et bannière (identique en clair
  /// et en sombre, avec du texte clair dessus).
  static const brand = Color(0xFF0F4A46);
  static const onBrand = Color(0xFFF4F7F6);

  /// Or doux : étoiles, traits, petits badges (jamais pour du texte courant).
  static const accent = Color(0xFFB8893E);

  /// Rouge fixe (bandeau hors ligne) : lisible avec du texte blanc dans les
  /// deux thèmes (en sombre, la couleur "error" est un rose pâle).
  static const danger = Color(0xFFB3261E);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0F4A46),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD4E8E5),
    onPrimaryContainer: Color(0xFF0A2F2C),
    secondary: accent,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF1E6D2),
    onSecondaryContainer: Color(0xFF3A2A0C),
    tertiary: Color(0xFF2E7D5B), // vert : "en stock"
    onTertiary: Colors.white,
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF14201F),
    onSurfaceVariant: Color(0xFF566B68),
    surfaceContainerHighest: Color(0xFFE6EEEC),
    outline: Color(0xFFC5D2CF),
    outlineVariant: Color(0xFFDDE6E4),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF62C7BB),
    onPrimary: Color(0xFF06211E),
    primaryContainer: Color(0xFF17403C),
    onPrimaryContainer: Color(0xFFCDEFEA),
    secondary: Color(0xFFE2C187),
    onSecondary: Color(0xFF2A1E08),
    secondaryContainer: Color(0xFF3A301D),
    onSecondaryContainer: Color(0xFFF3E3C2),
    tertiary: Color(0xFF7FD0A3),
    onTertiary: Color(0xFF08241A),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    surface: Color(0xFF172322),
    onSurface: Color(0xFFE4EEEC),
    onSurfaceVariant: Color(0xFF9DB3AF),
    surfaceContainerHighest: Color(0xFF213230),
    outline: Color(0xFF3B5551),
    outlineVariant: Color(0xFF263A37),
  );

  static const lightBackground = Color(0xFFF3F6F5);
  static const darkBackground = Color(0xFF0F1716);

  static ThemeData light() => _build(_lightScheme, lightBackground);
  static ThemeData dark() => _build(_darkScheme, darkBackground);

  static ThemeData _build(ColorScheme cs, Color background) {
    final base = ThemeData(colorScheme: cs, useMaterial3: true);
    final isDark = cs.brightness == Brightness.dark;

    // Les textes par défaut de Flutter sont en noir / blanc purs : on les
    // aligne sur la couleur de texte de la palette.
    final text = base.textTheme.apply(
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );

    RoundedRectangleBorder shape(double r, [BorderSide side = BorderSide.none]) =>
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r),
          side: side,
        );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      iconTheme: IconThemeData(color: cs.onSurface),
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(
          fontFamily: serif,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
        headlineMedium: text.headlineMedium?.copyWith(
          fontFamily: serif,
          fontWeight: FontWeight.w600,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontFamily: serif,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: cs.onSurface),
        actionsIconTheme: IconThemeData(color: cs.onSurface),
        titleTextStyle: TextStyle(
          color: cs.onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
        ),
      ),
      cardTheme: CardThemeData(
        color: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape(16, BorderSide(color: cs.outlineVariant)),
      ),
      dividerTheme: DividerThemeData(color: cs.outlineVariant, thickness: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: shape(14),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurface,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: cs.outline),
          shape: shape(14),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          shape: shape(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surface,
        isDense: false,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: border(cs.outline),
        enabledBorder: border(cs.outline),
        focusedBorder: border(cs.primary, 1.6),
        errorBorder: border(cs.error),
        focusedErrorBorder: border(cs.error, 1.6),
        labelStyle: TextStyle(color: cs.onSurfaceVariant),
        hintStyle: TextStyle(color: cs.onSurfaceVariant),
        prefixIconColor: cs.onSurfaceVariant,
        suffixIconColor: cs.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surface,
        side: BorderSide(color: cs.outline),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(color: cs.onSurface, fontSize: 13),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cs.primary,
        unselectedLabelColor: cs.onSurfaceVariant,
        indicatorColor: cs.primary,
        dividerColor: cs.outlineVariant,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        // Clair : teal profond. Sombre : gris-teal élevé (jamais un blanc pur).
        backgroundColor: isDark ? cs.surfaceContainerHighest : brand,
        contentTextStyle: TextStyle(color: isDark ? cs.onSurface : onBrand),
        actionTextColor: isDark ? cs.secondary : const Color(0xFFE2C187),
        shape: shape(12),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        shape: shape(20),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }
}
