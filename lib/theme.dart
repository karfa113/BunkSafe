import 'package:flutter/material.dart';

/// BunkSafe "sticker book" palette.
///
/// Forest-green paper stock, cream ink, and three flat accent stickers:
/// orange, yellow and lime. No gradients, no pure black or white.
abstract final class AppColors {
  static const bg = Color(0xFF1E4A37);
  static const panel = Color(0xFF17382A);
  static const ink = Color(0xFF0F2A1E);
  static const outline = Color(0xFF0B1F16);
  static const cream = Color(0xFFF5ECD7);
  static const secondary = Color(0xADF5ECD7); // cream @ 68%
  static const hairline = Color(0x1FF5ECD7); // cream @ 12%
  static const orange = Color(0xFFEA5328);
  static const yellow = Color(0xFFFAD524);
  static const lime = Color(0xFFB6F522);

  /// rgba(21,56,41,.78) glass used by the floating top bar.
  static const glass = Color(0xC7153829);

  /// Softer glass for the tab bar: rgba(21,56,41,.55).
  static const glassSoft = Color(0x8C153829);

  // Semantic attendance colors.
  static const present = lime;
  static const absent = orange;
  static const off = yellow;
  static const holiday = yellow;
  static const unmarked = secondary;
}

abstract final class AppFonts {
  static const display = 'Anton';
  static const body = 'Outfit';
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);
  static const med = Duration(milliseconds: 150);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, [Duration d = fast]) =>
      reduced(context) ? Duration.zero : d;
}

abstract final class AppText {
  static TextStyle display(double size, {Color color = AppColors.cream}) =>
      TextStyle(
        fontFamily: AppFonts.display,
        fontSize: size,
        height: .95,
        letterSpacing: .3,
        color: color,
      );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.cream,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: AppFonts.body,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static TextStyle get screenTitle => display(26);
  static TextStyle get section => display(20);
  static TextStyle get stat => display(30);
  static TextStyle get bodyText => body(14);
  static TextStyle get meta => body(12, color: AppColors.secondary);
  static TextStyle get caption =>
      body(11, weight: FontWeight.w600, color: AppColors.secondary);
  static TextStyle get tab => body(10.5, weight: FontWeight.w700);
  static TextStyle get button => body(13, weight: FontWeight.w700);
}

class AppTheme {
  const AppTheme._();
  static ThemeData sticker() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.lime,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.panel,
      onPrimaryContainer: AppColors.cream,
      secondary: AppColors.yellow,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.ink,
      onSecondaryContainer: AppColors.cream,
      tertiary: AppColors.orange,
      onTertiary: AppColors.cream,
      error: AppColors.orange,
      onError: AppColors.cream,
      surface: AppColors.panel,
      onSurface: AppColors.cream,
      onSurfaceVariant: AppColors.secondary,
      outline: AppColors.outline,
      outlineVariant: AppColors.hairline,
      shadow: AppColors.outline,
      scrim: AppColors.outline,
      inverseSurface: AppColors.cream,
      onInverseSurface: AppColors.ink,
      inversePrimary: AppColors.orange,
      surfaceTint: Colors.transparent,
    );

    final textTheme = TextTheme(
      displayLarge: AppText.display(44),
      displayMedium: AppText.display(36),
      displaySmall: AppText.display(30),
      headlineLarge: AppText.display(30),
      headlineMedium: AppText.display(28),
      headlineSmall: AppText.display(22),
      titleLarge: AppText.display(20),
      titleMedium: AppText.body(14, weight: FontWeight.w700),
      titleSmall: AppText.body(13, weight: FontWeight.w700),
      bodyLarge: AppText.body(15),
      bodyMedium: AppText.body(14),
      bodySmall: AppText.body(12, color: AppColors.secondary),
      labelLarge: AppText.body(13, weight: FontWeight.w700),
      labelMedium:
          AppText.body(11, weight: FontWeight.w700, letterSpacing: .4),
      labelSmall:
          AppText.body(11, weight: FontWeight.w600, color: AppColors.secondary),
    );

    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
      side: const BorderSide(color: AppColors.outline, width: 2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      focusColor: AppColors.lime.withValues(alpha: .24),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.display(28),
        iconTheme: const IconThemeData(color: AppColors.cream, size: 18),
      ),
      iconTheme: const IconThemeData(color: AppColors.cream, size: 18),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lime,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.hairline,
          disabledForegroundColor: AppColors.secondary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          minimumSize: const Size(48, 38),
          textStyle: AppText.button,
          shape: pill,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.cream,
          textStyle: AppText.button,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: pill,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.cream,
          side: const BorderSide(color: AppColors.outline, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          minimumSize: const Size(48, 38),
          textStyle: AppText.button,
          shape: pill,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.cream,
          iconSize: 18,
          minimumSize: const Size(40, 40),
          shape: const CircleBorder(),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: pill,
        extendedTextStyle: AppText.button,
        extendedIconLabelSpacing: 8,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.panel,
        contentTextStyle: AppText.body(13),
        actionTextColor: AppColors.lime,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
        titleTextStyle: AppText.display(22),
        contentTextStyle: AppText.body(14, color: AppColors.secondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0x990B1F16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.cream,
        textColor: AppColors.cream,
        titleTextStyle: AppText.body(14, weight: FontWeight.w700),
        subtitleTextStyle: AppText.body(12, color: AppColors.secondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ink,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        labelStyle: AppText.body(12, color: AppColors.secondary),
        floatingLabelStyle: AppText.body(12, color: AppColors.lime),
        hintStyle: AppText.body(13, color: AppColors.secondary),
        prefixIconColor: AppColors.secondary,
        suffixIconColor: AppColors.secondary,
        errorStyle: AppText.body(11, color: AppColors.orange),
        helperStyle: AppText.body(11, color: AppColors.secondary),
        border: _inputBorder(AppColors.outline),
        enabledBorder: _inputBorder(AppColors.outline),
        focusedBorder: _inputBorder(AppColors.lime, width: 2),
        errorBorder: _inputBorder(AppColors.orange),
        focusedErrorBorder: _inputBorder(AppColors.orange, width: 2),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 6,
        activeTrackColor: AppColors.lime,
        inactiveTrackColor: AppColors.ink,
        thumbColor: AppColors.lime,
        overlayColor: Color(0x3DB6F522),
        valueIndicatorColor: AppColors.lime,
        valueIndicatorTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          color: AppColors.ink,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 18),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.ink : AppColors.cream),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.lime : AppColors.ink),
        trackOutlineColor:
            const WidgetStatePropertyAll<Color>(AppColors.outline),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.lime
                : AppColors.secondary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.ink,
        selectedColor: AppColors.lime,
        secondarySelectedColor: AppColors.lime,
        disabledColor: AppColors.ink,
        labelStyle: AppText.body(12, weight: FontWeight.w600),
        secondaryLabelStyle: AppText.body(12, weight: FontWeight.w700,
            color: AppColors.ink),
        checkmarkColor: AppColors.ink,
        side: const BorderSide(color: AppColors.outline, width: 2),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lime,
        linearTrackColor: AppColors.ink,
        circularTrackColor: AppColors.ink,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.lime,
        headerForegroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
        dayForegroundColor:
            WidgetStatePropertyAll<Color>(AppColors.cream),
        todayForegroundColor:
            WidgetStatePropertyAll<Color>(AppColors.yellow),
        rangeSelectionBackgroundColor: AppColors.lime.withValues(alpha: .25),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.lime,
        selectionColor: AppColors.lime.withValues(alpha: .3),
        selectionHandleColor: AppColors.lime,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.outline, width: 1.5),
        ),
        textStyle: AppText.body(11, weight: FontWeight.w600),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1.5}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// Disables the Android stretch/glow overscroll so dragging a list never
/// elongates the UI.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
