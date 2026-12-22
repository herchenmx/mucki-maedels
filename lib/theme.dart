import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Warm "gym journal" look: cream paper (or deep plum at night), plum ink and
/// one coral accent. Headings use a soft serif, everything else a clean sans.
/// Fonts are bundled (assets/fonts) so the PWA never needs a font CDN.
class Palette {
  static const coral = Color(0xFFE8694A);
  static const coralDark = Color(0xFFF08A6E);
  static const plum = Color(0xFF2B1B2E);
  static const cream = Color(0xFFF7F0E6);
  static const sand = Color(0xFFEFE4D4);
  static const night = Color(0xFF1B1220);
  static const nightCard = Color(0xFF2A1D30);
}

const _serif = 'Fraunces';
const _sans = 'DMSans';

ColorScheme _scheme(Brightness b) {
  final dark = b == Brightness.dark;
  return ColorScheme(
    brightness: b,
    primary: dark ? Palette.coralDark : Palette.coral,
    onPrimary: dark ? Palette.night : Colors.white,
    secondary: dark ? Palette.cream : Palette.plum,
    onSecondary: dark ? Palette.night : Palette.cream,
    tertiary: dark ? const Color(0xFF6FCFC0) : const Color(0xFF1F7A6D),
    onTertiary: dark ? Palette.night : Colors.white,
    error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E),
    onError: dark ? const Color(0xFF690005) : Colors.white,
    errorContainer: dark ? const Color(0xFF5C1A17) : const Color(0xFFFFE1DC),
    onErrorContainer: dark ? const Color(0xFFFFDAD6) : const Color(0xFF5A0E08),
    surface: dark ? Palette.night : Palette.cream,
    onSurface: dark ? Palette.cream : Palette.plum,
    onSurfaceVariant: dark ? const Color(0xFFCDBFC9) : const Color(0xFF6B5A6E),
    surfaceContainerLowest: dark ? Palette.night : Colors.white,
    surfaceContainerLow: dark ? Palette.nightCard : const Color(0xFFFBF7F1),
    surfaceContainer: dark ? Palette.nightCard : Palette.sand,
    surfaceContainerHigh: dark ? const Color(0xFF362640) : const Color(0xFFE8DAC6),
    surfaceContainerHighest: dark ? const Color(0xFF42304D) : const Color(0xFFE0D0B8),
    primaryContainer: dark ? const Color(0xFF5A2E2A) : const Color(0xFFFFD9CF),
    onPrimaryContainer: dark ? const Color(0xFFFFD9CF) : const Color(0xFF5A1D10),
    secondaryContainer: dark ? const Color(0xFF42304D) : const Color(0xFFE6D8C3),
    onSecondaryContainer: dark ? Palette.cream : Palette.plum,
    outline: dark ? const Color(0xFF8E7F93) : const Color(0xFF9C8B9E),
    outlineVariant: dark ? const Color(0xFF45344B) : const Color(0xFFDCCDB8),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = _scheme(brightness);
  final base = ThemeData(brightness: brightness, colorScheme: scheme, useMaterial3: true);

  TextStyle serif(double size, {FontWeight w = FontWeight.w700, double h = 1.15}) => TextStyle(
        fontFamily: _serif,
        fontSize: size,
        fontWeight: w,
        height: h,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      );

  // Same scale as before, so the hierarchy rules (section header > contents)
  // still hold: titleLarge is the section header, titleMedium the key value.
  final text = base.textTheme.apply(fontFamily: _sans, bodyColor: scheme.onSurface, displayColor: scheme.onSurface).copyWith(
        displayLarge: serif(48),
        displayMedium: serif(40),
        displaySmall: serif(34),
        headlineLarge: serif(30),
        headlineMedium: serif(26),
        headlineSmall: serif(22),
        titleLarge: serif(22),
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      // There is no back arrow: this one brings the swipe-from-the-left-edge gesture.
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: serif(20),
      foregroundColor: scheme.onSurface,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      // Underline-style border (no outline), so floating labels sit inside the
      // rounded field instead of straddling its edge.
      contentPadding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
      border: UnderlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      enabledBorder: UnderlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      focusedBorder: UnderlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      floatingLabelStyle: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: Colors.transparent,
      selectedColor: scheme.primaryContainer,
      labelStyle: TextStyle(fontFamily: _sans, fontWeight: FontWeight.w600, color: scheme.onSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: const TextStyle(fontFamily: _sans, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: const TextStyle(fontFamily: _sans, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: _sans, fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.secondary,
      foregroundColor: scheme.onSecondary,
      elevation: 2,
      shape: const StadiumBorder(),
      extendedTextStyle: const TextStyle(fontFamily: _sans, fontWeight: FontWeight.w700),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outline,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      titleTextStyle: serif(24),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        selectedBackgroundColor: scheme.secondary,
        selectedForegroundColor: scheme.onSecondary,
        textStyle: const TextStyle(fontFamily: _sans, fontWeight: FontWeight.w700),
      ),
    ),
    sliderTheme: base.sliderTheme.copyWith(trackHeight: 6, activeTrackColor: scheme.primary),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 20)),
  );
}
