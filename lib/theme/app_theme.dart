import 'package:material_ui/material_ui.dart';

/// The app's look, taken from the kopitiam and hawker centre: pandan green,
/// kaya yellow and chilli red on cool tile white, with deep green ink for
/// text instead of black.
///
/// Fonts: Bricolage Grotesque (headings and numbers, a bit like hand-painted
/// stall signs) and Instrument Sans (everything else).
abstract final class AppColors {
  /// Cool, slightly green white, like kopitiam wall tiles. The page colour.
  static const tile = Color(0xFFF1F5F2);

  /// Raised surfaces: cards, dialogs, the nav bar.
  static const paper = Color(0xFFFFFFFF);

  static const pandan = Color(0xFF0F6B45);
  static const pandanDeep = Color(0xFF0A4A30);
  static const pandanMist = Color(0xFFDCEBE2);

  static const kaya = Color(0xFFF2B530);
  static const kayaMist = Color(0xFFFCEFC9);

  static const chilli = Color(0xFFC8341E);
  static const chilliMist = Color(0xFFF9E1DC);

  /// Health cautions (orange-brown, like teh).
  static const teh = Color(0xFFB0601A);

  /// Text.
  static const ink = Color(0xFF10291D);
  static const inkSoft = Color(0xFF4E6458);

  /// Outlines and dividers.
  static const line = Color(0xFFD3DFD7);

  // Meals, used the same way on the Log plate and in Reports.
  static const breakfast = kaya;
  static const lunch = pandan;
  static const dinner = Color(0xFF2F4E8C); // blue-and-white porcelain
  static const snack = Color(0xFFD9677A); // ang ku kueh pink

  // Macros.
  static const protein = Color(0xFF2F4E8C);
  static const carbs = kaya;
  static const fat = chilli;
}

abstract final class AppFonts {
  static const display = 'Bricolage';
  static const body = 'Instrument';

  /// Bricolage at [size], with real weight and width set on the variable
  /// font. [width] below 100 is narrower, like a stall signboard.
  static TextStyle heading(double size, {double weight = 700, double width = 92, Color? color, double? height}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: _weight(weight),
        fontVariations: [
          FontVariation('wght', weight),
          FontVariation('wdth', width),
          FontVariation('opsz', size.clamp(12, 96).toDouble()),
        ],
        letterSpacing: size >= 28 ? -0.6 : -0.2,
        height: height ?? 1.1,
        color: color,
      );

  /// Instrument Sans at [size].
  static TextStyle text(double size, {double weight = 420, Color? color, double height = 1.4}) =>
      TextStyle(
        fontFamily: body,
        fontSize: size,
        fontWeight: _weight(weight),
        fontVariations: [FontVariation('wght', weight)],
        height: height,
        color: color,
      );

  static FontWeight _weight(double w) =>
      FontWeight.values[((w / 100).round() - 1).clamp(0, 8)];
}

abstract final class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.pandan,
      onPrimary: Colors.white,
      primaryContainer: AppColors.pandanMist,
      onPrimaryContainer: AppColors.pandanDeep,
      secondary: AppColors.kaya,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.kayaMist,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.dinner,
      onTertiary: Colors.white,
      error: AppColors.chilli,
      onError: Colors.white,
      errorContainer: AppColors.chilliMist,
      onErrorContainer: Color(0xFF5E1407),
      surface: AppColors.tile,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkSoft,
      surfaceContainerLowest: AppColors.paper,
      surfaceContainerLow: AppColors.paper,
      surfaceContainer: AppColors.paper,
      surfaceContainerHigh: Color(0xFFE8EFEA),
      surfaceContainerHighest: Color(0xFFE2EAE4),
      outline: Color(0xFFA7B8AD),
      outlineVariant: AppColors.line,
      inverseSurface: AppColors.ink,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.pandanMist,
    );

    final textTheme = TextTheme(
      displayLarge: AppFonts.heading(52, weight: 760, width: 85),
      displayMedium: AppFonts.heading(44, weight: 760, width: 85),
      displaySmall: AppFonts.heading(36, weight: 740, width: 88),
      headlineLarge: AppFonts.heading(32, weight: 720),
      headlineMedium: AppFonts.heading(28, weight: 720),
      headlineSmall: AppFonts.heading(24, weight: 700),
      titleLarge: AppFonts.heading(21, weight: 680),
      titleMedium: AppFonts.text(16.5, weight: 620),
      titleSmall: AppFonts.text(14.5, weight: 620),
      bodyLarge: AppFonts.text(16),
      bodyMedium: AppFonts.text(14.5),
      bodySmall: AppFonts.text(12.5, color: AppColors.inkSoft),
      labelLarge: AppFonts.text(15, weight: 620),
      labelMedium: AppFonts.text(13, weight: 560),
      labelSmall: AppFonts.text(11.5, weight: 560),
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    final radius14 = BorderRadius.circular(14);
    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: radius14,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.tile,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.tile,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        toolbarHeight: 64,
        titleTextStyle: AppFonts.heading(26, weight: 760, width: 88, color: AppColors.ink),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pandan,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: radius14),
          textStyle: AppFonts.text(15, weight: 640),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.pandanDeep,
          backgroundColor: AppColors.paper,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(color: AppColors.line, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: radius14),
          textStyle: AppFonts.text(15, weight: 620),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.pandan,
          textStyle: AppFonts.text(14.5, weight: 620),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: field(AppColors.line),
        enabledBorder: field(AppColors.line),
        focusedBorder: field(AppColors.pandan, 2),
        errorBorder: field(AppColors.chilli),
        focusedErrorBorder: field(AppColors.chilli, 2),
        labelStyle: AppFonts.text(15, color: AppColors.inkSoft),
        hintStyle: AppFonts.text(15, color: AppColors.inkSoft),
        prefixIconColor: AppColors.inkSoft,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.paper,
        selectedColor: AppColors.kayaMist,
        checkmarkColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: AppFonts.text(13.5, weight: 560, color: AppColors.ink),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: AppColors.kaya,
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected) ? AppColors.ink : AppColors.inkSoft,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => AppFonts.text(
              12.5,
              weight: states.contains(WidgetState.selected) ? 680 : 500,
              color: states.contains(WidgetState.selected) ? AppColors.ink : AppColors.inkSoft,
            )),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.ink,
        unselectedLabelColor: AppColors.inkSoft,
        labelStyle: AppFonts.heading(16, weight: 700),
        unselectedLabelStyle: AppFonts.heading(16, weight: 520),
        indicatorColor: AppColors.kaya,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.line,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.kaya, width: 4),
          borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: AppFonts.heading(22, weight: 700, color: AppColors.ink),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        contentTextStyle: AppFonts.text(14.5, color: Colors.white),
        actionTextColor: AppColors.kaya,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: AppFonts.text(16, weight: 600, color: AppColors.ink),
        subtitleTextStyle: AppFonts.text(13.5, color: AppColors.inkSoft),
        iconColor: AppColors.inkSoft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.pandan,
        linearTrackColor: AppColors.pandanMist,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.pandan : AppColors.line),
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pandan,
        foregroundColor: Colors.white,
      ),
    );
  }
}
