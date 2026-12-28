import 'package:material_ui/material_ui.dart';

const Color seedColor = Color(0xFF0D9488);

enum AppPalette {
  teal(seedColor),
  blue(Color(0xFF2F6FDE)),
  violet(Color(0xFF7A4FD0)),
  rose(Color(0xFFC2416B)),
  orange(Color(0xFFC7651B)),
  green(Color(0xFF3F8F3A)),

  /// Takes its color from the phone, where Android offers one.
  wallpaper(null);

  const AppPalette(this.seed);

  final Color? seed;
}

ColorScheme _buildScheme(Brightness brightness, Color seed) {
  final light = brightness == Brightness.light;
  final base = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
  );
  // The warm accents were picked by hand for the original teal.
  if (seed != seedColor) return base;
  return base.copyWith(
    secondary: light ? const Color(0xFF8B4E00) : const Color(0xFFFFB86A),
    onSecondary: light ? Colors.white : const Color(0xFF492900),
    secondaryContainer: light
        ? const Color(0xFFFFDCBE)
        : const Color(0xFF683D00),
    onSecondaryContainer: light
        ? const Color(0xFF2E1500)
        : const Color(0xFFFFDCBE),
    tertiary: light ? const Color(0xFF3F6375) : const Color(0xFFA7CCE1),
    onTertiary: light ? Colors.white : const Color(0xFF0F3444),
    tertiaryContainer: light
        ? const Color(0xFFC3E8FE)
        : const Color(0xFF274B5D),
    onTertiaryContainer: light
        ? const Color(0xFF00344A)
        : const Color(0xFFC3E8FE),
  );
}

ThemeData buildAppTheme(Brightness brightness, {Color seed = seedColor}) {
  final scheme = _buildScheme(brightness, seed);
  final isDark = brightness == Brightness.dark;
  final typography = Typography.material2025(colorScheme: scheme);
  final baseText = (isDark ? typography.white : typography.black).apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  final textTheme = baseText;

  const expressiveButton = ButtonStyle(
    sizeVariant: ButtonSizeVariant.medium,
    shapeVariant: ButtonShapeVariant.round,
  );

  final filledTheme = FilledButtonThemeData(
    style: expressiveButton,
    variant: StyleVariant.material3Expressive,
  );
  final rounded = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(24),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    typography: typography,
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: scheme.surface,
    filledButtonTheme: filledTheme,
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: expressiveButton.copyWith(
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
      ),
      variant: StyleVariant.material3Expressive,
    ),
    textButtonTheme: TextButtonThemeData(
      style: const ButtonStyle(
        sizeVariant: ButtonSizeVariant.small,
        shapeVariant: ButtonShapeVariant.round,
      ),
      variant: StyleVariant.material3Expressive,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: const ButtonStyle(
        sizeVariant: ButtonSizeVariant.medium,
        shapeVariant: ButtonShapeVariant.round,
      ),
      variant: StyleVariant.material3Expressive,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(shapeVariant: ButtonShapeVariant.round),
      variant: StyleVariant.material3Expressive,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      elevation: 3,
      focusElevation: 3,
      hoverElevation: 3,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(22)),
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 60),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 24),
      extendedIconLabelSpacing: 12,
      extendedTextStyle: textTheme.labelLargeEmphasized,
      variant: StyleVariant.material3Expressive,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainerHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: scheme.primary),
      errorStyle: TextStyle(color: scheme.error),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      modalBackgroundColor: scheme.surfaceContainerLow,
      modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.36),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      clipBehavior: Clip.antiAlias,
      showDragHandle: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32)),
      titleTextStyle: textTheme.headlineSmallEmphasized?.copyWith(
        color: scheme.onSurface,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      actionTextColor: scheme.inversePrimary,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      elevation: 3,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      selectedColor: scheme.secondaryContainer,
      labelStyle: textTheme.labelLargeEmphasized,
      secondaryLabelStyle: textTheme.labelLargeEmphasized?.copyWith(
        color: scheme.onSecondaryContainer,
      ),
      shape: rounded,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      showCheckmark: false,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(32)),
      hourMinuteShape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      dayPeriodShape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(
        scheme.outlineVariant.withValues(alpha: 0.7),
      ),
      radius: const Radius.circular(8),
      thickness: const WidgetStatePropertyAll(4),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.3),
      selectionHandleColor: scheme.primary,
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );
}
