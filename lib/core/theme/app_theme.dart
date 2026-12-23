import 'package:material_ui/material_ui.dart';

/// Identity: a house tour. Deep emerald + gold + ivory, blueprint plans,
/// arched doors. Deliberately NOT a seeded generic scheme: the palette and
/// shapes below are hand-picked so this app never looks like its siblings.
///
/// Raw brand constants are brightness-agnostic; anything drawn as text or
/// an icon MUST go through [AppColors.correct], [AppColors.wrong] or
/// [AppColors.warning], which meet WCAG AA (>= 4.5:1) on both themes.
class AppColors {
  static const Color emeraldDeep = Color(0xFF063B2E); // header / blueprint bg
  static const Color emerald = Color(0xFF0A5C44); // primary
  static const Color emeraldSoft = Color(0xFFDCEDE3); // container tint
  static const Color gold = Color(0xFFC9A227); // key / roof / accents
  static const Color goldBright = Color(0xFFE3B341);
  static const Color ivory = Color(0xFFF7F1E3); // light background
  static const Color ivoryCard = Color(0xFFFFFBF0);
  static const Color ink = Color(0xFF1C2A24); // text on ivory
  static const Color nightBg = Color(0xFF0B1F19); // dark background
  static const Color nightCard = Color(0xFF143128);

  // Back-compat names used across the app.
  static const Color seed = emerald;

  static const Color _correctLight = Color(0xFF1B7340);
  static const Color _wrongLight = Color(0xFFB3261E);
  static const Color _warningLight = Color(0xFF7A4E00);
  static const Color _correctDark = Color(0xFF7BD89B);
  static const Color _wrongDark = Color(0xFFF2B8B5);
  static const Color _warningDark = Color(0xFFF2C66D);

  static bool _isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color correct(BuildContext context) =>
      _isLight(context) ? _correctLight : _correctDark;
  static Color wrong(BuildContext context) =>
      _isLight(context) ? _wrongLight : _wrongDark;
  static Color warning(BuildContext context) =>
      _isLight(context) ? _warningLight : _warningDark;

  static Color correctFill(BuildContext context) =>
      correct(context).withValues(alpha: 0.12);
  static Color wrongFill(BuildContext context) =>
      wrong(context).withValues(alpha: 0.12);
}

/// The "deed" card shape: two generous corners, two tight ones, like a
/// folded property deed. Used for cards across the app.
const deedShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.only(
    topLeft: Radius.circular(26),
    topRight: Radius.circular(8),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(26),
  ),
);

class AppTheme {
  static ThemeData build(Brightness brightness) {
    final light = brightness == Brightness.light;
    final scheme = light
        ? const ColorScheme.light(
            primary: AppColors.emerald,
            onPrimary: AppColors.ivory,
            primaryContainer: AppColors.emeraldSoft,
            onPrimaryContainer: AppColors.emeraldDeep,
            secondary: AppColors.gold,
            onSecondary: AppColors.ink,
            secondaryContainer: Color(0xFFF3E3B3),
            onSecondaryContainer: Color(0xFF5C4700),
            surface: AppColors.ivory,
            onSurface: AppColors.ink,
            surfaceContainerHighest: Color(0xFFEFE6D2),
            surfaceContainerLow: AppColors.ivoryCard,
            outline: Color(0xFF8AA294),
            error: Color(0xFFB3261E),
          )
        : const ColorScheme.dark(
            primary: Color(0xFF7BD8B0),
            onPrimary: AppColors.emeraldDeep,
            primaryContainer: AppColors.emerald,
            onPrimaryContainer: AppColors.ivory,
            secondary: AppColors.goldBright,
            onSecondary: AppColors.ink,
            secondaryContainer: Color(0xFF5C4700),
            onSecondaryContainer: Color(0xFFF3E3B3),
            surface: AppColors.nightBg,
            onSurface: AppColors.ivory,
            surfaceContainerHighest: AppColors.nightCard,
            surfaceContainerLow: AppColors.nightCard,
            outline: Color(0xFF5E7A6C),
            error: Color(0xFFF2B8B5),
          );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: light ? AppColors.ivoryCard : AppColors.nightCard,
        shape: deedShape.copyWith(
          side: BorderSide(
            color: light
                ? AppColors.gold.withValues(alpha: 0.45)
                : AppColors.gold.withValues(alpha: 0.30),
            width: 1.2,
          ),
        ),
      ),
      // Tabs that sit in an app bar inherit the scheme's primary colour, which is
      // the app bar's own colour: the selected label disappeared into the bar and
      // the unselected one was nearly black on emerald. Selected is the light
      // gold the design already uses for emphasis, unselected a legible muted
      // ivory, and both read on the emerald bar.
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.goldBright,
        unselectedLabelColor: AppColors.ivory,
        indicatorColor: AppColors.goldBright,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        // Clear top bar on every screen: deep emerald with ivory text so
        // the user always sees where they are (owner feedback 2026-12-17).
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: AppColors.ivory,
        elevation: 0,
        titleTextStyle: const TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: AppColors.ivory,
        ),
        iconTheme: const IconThemeData(color: AppColors.ivory, size: 27),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:
            light ? AppColors.ivoryCard : AppColors.emeraldDeep,
        indicatorColor: AppColors.gold.withValues(alpha: 0.35),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? (light ? AppColors.emerald : AppColors.goldBright)
                : scheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: light ? AppColors.emerald : AppColors.goldBright,
          foregroundColor: light ? AppColors.ivory : AppColors.ink,
          textStyle:
              const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
        linearTrackColor: Color(0xFFE4D9BE),
      ),
      // Large, bold, easy-to-read type: one clear step per screen.
      textTheme: TextTheme(
        headlineSmall: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
        titleLarge: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
        titleMedium: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
        bodyLarge: TextStyle(
            fontSize: 19, height: 1.4, color: scheme.onSurface),
        bodyMedium: TextStyle(
            fontSize: 17, height: 1.4, color: scheme.onSurface),
        bodySmall: TextStyle(
            fontSize: 15, height: 1.35, color: scheme.onSurface),
        titleSmall: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
        labelLarge: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
        labelMedium: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface),
      ),
    );
  }
}
