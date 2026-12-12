import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moon_design/moon_design.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'page_transitions.dart';

final preferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('Shared preferences were not initialized');
});

final appearanceProvider = NotifierProvider<Appearance, ThemeMode>(
  Appearance.new,
);

class Appearance extends Notifier<ThemeMode> {
  static const _key = 'classdrop.theme';

  @override
  ThemeMode build() {
    final saved = ref.watch(preferencesProvider).getString(_key);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> select(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesProvider).setString(_key, mode.name);
  }
}

abstract final class ClassDropTheme {
  static const pageInset = 16.0;
  static const cardRadius = 16.0;
  static const dockRadius = 24.0;

  static const _snow = Color(0xFFF8F9FA);
  static const _platinum = Color(0xFFE9ECEF);
  static const _alabaster = Color(0xFFDEE2E6);
  static const _paleSlate = Color(0xFFCED4DA);
  static const _silverSlate = Color(0xFFADB5BD);
  static const _slate = Color(0xFF6C757D);
  static const _iron = Color(0xFF495057);
  static const _gunmetal = Color(0xFF343A40);
  static const _shadow = Color(0xFF212529);
  static const _nearBlack = Color(0xFF101214);

  static const light = ColorScheme(
    brightness: Brightness.light,
    primary: _nearBlack,
    onPrimary: _snow,
    primaryContainer: _gunmetal,
    onPrimaryContainer: _snow,
    secondary: _iron,
    onSecondary: _snow,
    secondaryContainer: _paleSlate,
    onSecondaryContainer: _shadow,
    tertiary: _gunmetal,
    onTertiary: _snow,
    surface: _platinum,
    surfaceDim: _paleSlate,
    surfaceBright: _snow,
    surfaceContainerLowest: _snow,
    surfaceContainerLow: Color(0xFFF1F3F5),
    surfaceContainer: _platinum,
    surfaceContainerHigh: _alabaster,
    surfaceContainerHighest: _paleSlate,
    onSurface: _shadow,
    onSurfaceVariant: _iron,
    outline: _slate,
    outlineVariant: _paleSlate,
    scrim: Colors.black,
    error: _iron,
    onError: _snow,
    errorContainer: _alabaster,
    onErrorContainer: _nearBlack,
    inverseSurface: _shadow,
    onInverseSurface: _snow,
    inversePrimary: _paleSlate,
  );

  static const dark = ColorScheme(
    brightness: Brightness.dark,
    primary: _snow,
    onPrimary: _nearBlack,
    primaryContainer: _gunmetal,
    onPrimaryContainer: _snow,
    secondary: _paleSlate,
    onSecondary: _shadow,
    secondaryContainer: _iron,
    onSecondaryContainer: _snow,
    tertiary: _silverSlate,
    onTertiary: _nearBlack,
    surface: _nearBlack,
    surfaceDim: _nearBlack,
    surfaceBright: _gunmetal,
    surfaceContainerLowest: Color(0xFF090A0B),
    surfaceContainerLow: _shadow,
    surfaceContainer: Color(0xFF2A2E33),
    surfaceContainerHigh: _gunmetal,
    surfaceContainerHighest: _iron,
    onSurface: _snow,
    onSurfaceVariant: _paleSlate,
    outline: _silverSlate,
    outlineVariant: _gunmetal,
    scrim: Colors.black,
    error: _paleSlate,
    onError: _nearBlack,
    errorContainer: _gunmetal,
    onErrorContainer: _snow,
    inverseSurface: _platinum,
    onInverseSurface: _shadow,
    inversePrimary: _nearBlack,
  );

  static ThemeData build(ColorScheme colors, {bool persian = false}) {
    final bodyFont = persian ? 'Vazirmatn' : 'Sora';
    TextStyle headline(
      double size,
      double height,
      FontWeight weight,
      double spacing,
    ) => TextStyle(
      fontFamily: persian ? 'Vazirmatn' : 'Instrument Sans',
      fontFamilyFallback: const ['Vazirmatn'],
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: persian ? 0 : spacing,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.outline),
    );
    final overlayShape = MoonSquircleBorder(
      borderRadius: MoonSquircleBorderRadius(cornerRadius: 12),
      side: BorderSide(color: colors.outlineVariant),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      pageTransitionsTheme: classDropPageTransitions,
      extensions: [_moonTheme(colors, bodyFont)],
      scaffoldBackgroundColor: colors.surface,
      fontFamily: bodyFont,
      fontFamilyFallback: const ['Vazirmatn'],
      textTheme: TextTheme(
        displayLarge: headline(36, 44, FontWeight.w700, -0.5),
        headlineMedium: headline(28, 36, FontWeight.w700, -0.4),
        headlineSmall: headline(24, 32, FontWeight.w700, -0.3),
        titleLarge: headline(20, 28, FontWeight.w600, -0.2),
        titleMedium: headline(16, 23, FontWeight.w600, 0),
        bodyLarge: const TextStyle(fontSize: 15, height: 22 / 15),
        bodyMedium: const TextStyle(fontSize: 13, height: 19 / 13),
        labelLarge: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: const TextStyle(
          fontSize: 11,
          height: 14 / 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        color: colors.brightness == Brightness.dark
            ? colors.surfaceContainerLow
            : colors.surfaceContainerLowest,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: MoonSquircleBorder(
          borderRadius: MoonSquircleBorderRadius(cornerRadius: cardRadius),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        selectedIconTheme: IconThemeData(color: colors.primary),
        selectedLabelTextStyle: TextStyle(
          color: colors.primary,
          fontFamily: bodyFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionHandleColor: colors.primary,
        selectionColor: colors.primary.withValues(alpha: 0.25),
      ),
    );
  }

  static MoonTheme _moonTheme(ColorScheme colors, String fontFamily) {
    final isDark = colors.brightness == Brightness.dark;
    final base = isDark ? MoonTokens.dark : MoonTokens.light;
    final typography = base.typography;
    return MoonTheme(
      tokens: base.copyWith(
        colors: _moonColors(colors, base.colors),
        complementaryColors: _moonColors(
          isDark ? light : dark,
          base.complementaryColors,
        ),
        typography: typography.copyWith(
          body: typography.body.apply(
            fontFamily: fontFamily,
            fontFamilyFallback: const ['Vazirmatn'],
          ),
          heading: typography.heading.apply(
            fontFamily: fontFamily,
            fontFamilyFallback: const ['Vazirmatn'],
          ),
        ),
      ),
    );
  }

  static MoonColors _moonColors(ColorScheme colors, MoonColors base) =>
      base.copyWith(
        piccolo: colors.primary,
        hit: colors.secondary,
        beerus: colors.outlineVariant,
        goku: colors.surface,
        gohan: colors.surfaceContainerLow,
        bulma: colors.onSurface,
        trunks: colors.onSurfaceVariant,
        goten: colors.onPrimary,
        popo: colors.onSurface,
        jiren: colors.primary.withValues(alpha: 0.12),
        heles: colors.outline.withValues(alpha: 0.16),
        zeno: colors.scrim.withValues(alpha: 0.56),
        chichi: colors.error,
        chichi60: colors.error.withValues(alpha: 0.56),
        chichi10: colors.error.withValues(alpha: 0.08),
        textPrimary: colors.onSurface,
        textSecondary: colors.onSurfaceVariant,
        iconPrimary: colors.onSurface,
        iconSecondary: colors.onSurfaceVariant,
      );
}

TextStyle metadataStyle(BuildContext context) => TextStyle(
  fontFamily: Localizations.localeOf(context).languageCode == 'fa'
      ? 'Vazirmatn'
      : 'Space Mono',
  fontFamilyFallback: const ['Vazirmatn'],
  fontSize: 11,
  height: 16 / 11,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);
