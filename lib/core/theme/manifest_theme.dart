import 'package:flutter/material.dart';

@immutable
class ManifestThemeColors {
  const ManifestThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.primary,
    required this.secondary,
    required this.onPrimary,
    required this.text,
    required this.muted,
    required this.border,
  });

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color primary;
  final Color secondary;
  final Color onPrimary;
  final Color text;
  final Color muted;
  final Color border;
}

@immutable
class ManifestPalette {
  const ManifestPalette({
    required this.id,
    required this.name,
    required this.description,
    required this.light,
    required this.dark,
    this.darkOnly = false,
  });

  final String id;
  final String name;
  final String description;
  final ManifestThemeColors light;
  final ManifestThemeColors dark;
  final bool darkOnly;

  ManifestThemeColors get preview => darkOnly ? dark : light;
}

class ManifestTheme {
  static const palettes = <ManifestPalette>[
    ManifestPalette(
      id: 'pure',
      name: 'Pure White',
      description: 'Clean white, soft lavender, and crisp contrast',
      light: ManifestThemeColors(
        background: Color(0xFFFFFFFF),
        surface: Color(0xFFFFFFFF),
        surfaceVariant: Color(0xFFF4F1F7),
        primary: Color(0xFF71667F),
        secondary: Color(0xFFA59AAF),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF2D2933),
        muted: Color(0xFF756F7B),
        border: Color(0xFFE7E3EA),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF18171C),
        surface: Color(0xFF232127),
        surfaceVariant: Color(0xFF302D35),
        primary: Color(0xFFC1B6CA),
        secondary: Color(0xFFD5CDDD),
        onPrimary: Color(0xFF25212B),
        text: Color(0xFFF4F1F6),
        muted: Color(0xFFBDB6C3),
        border: Color(0xFF45414C),
      ),
    ),
    ManifestPalette(
      id: 'still',
      name: 'Still Sage',
      description: 'Ivory, soft sage, and quiet editorial type',
      light: ManifestThemeColors(
        background: Color(0xFFF6F7F1),
        surface: Color(0xFFFDFEF9),
        surfaceVariant: Color(0xFFEAF0E7),
        primary: Color(0xFF788D72),
        secondary: Color(0xFF91A488),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF2F3B32),
        muted: Color(0xFF6F7C70),
        border: Color(0xFFDDE5DC),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF161D18),
        surface: Color(0xFF202A23),
        surfaceVariant: Color(0xFF2B382F),
        primary: Color(0xFFA8BEA0),
        secondary: Color(0xFFC1D2B9),
        onPrimary: Color(0xFF1A241D),
        text: Color(0xFFEAF0E8),
        muted: Color(0xFFB2BEB0),
        border: Color(0xFF3D4B40),
      ),
    ),
    ManifestPalette(
      id: 'linen',
      name: 'Warm Linen',
      description: 'Oat, parchment, and gentle mushroom',
      light: ManifestThemeColors(
        background: Color(0xFFF7F3EA),
        surface: Color(0xFFFFFDF7),
        surfaceVariant: Color(0xFFF1EADD),
        primary: Color(0xFF89745D),
        secondary: Color(0xFFA18A6D),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF433B31),
        muted: Color(0xFF7A7166),
        border: Color(0xFFE5DCCF),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF201C17),
        surface: Color(0xFF2C261F),
        surfaceVariant: Color(0xFF393127),
        primary: Color(0xFFC7AB88),
        secondary: Color(0xFFD4BEA1),
        onPrimary: Color(0xFF2E261D),
        text: Color(0xFFF1EAE0),
        muted: Color(0xFFC5B8A7),
        border: Color(0xFF4D4336),
      ),
    ),
    ManifestPalette(
      id: 'mist',
      name: 'Misty Blue',
      description: 'Cloud, pale blue-grey, and sea glass',
      light: ManifestThemeColors(
        background: Color(0xFFF1F5F5),
        surface: Color(0xFFFCFFFF),
        surfaceVariant: Color(0xFFE5EEF0),
        primary: Color(0xFF6F8C93),
        secondary: Color(0xFF8CA9AC),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF304247),
        muted: Color(0xFF6F8286),
        border: Color(0xFFD9E5E7),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF151E21),
        surface: Color(0xFF202D31),
        surfaceVariant: Color(0xFF2C3B40),
        primary: Color(0xFFA6C3C6),
        secondary: Color(0xFFBDD6D6),
        onPrimary: Color(0xFF172528),
        text: Color(0xFFE7F0F1),
        muted: Color(0xFFB2C4C5),
        border: Color(0xFF405257),
      ),
    ),
    ManifestPalette(
      id: 'blush',
      name: 'Rose Clay',
      description: 'Shell, dusty rose, and warm stone',
      light: ManifestThemeColors(
        background: Color(0xFFF8F1F1),
        surface: Color(0xFFFFFCFB),
        surfaceVariant: Color(0xFFF2E4E5),
        primary: Color(0xFFA97D85),
        secondary: Color(0xFFC2959A),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF49373C),
        muted: Color(0xFF806B70),
        border: Color(0xFFEBDCDD),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF21191C),
        surface: Color(0xFF302327),
        surfaceVariant: Color(0xFF3C2C31),
        primary: Color(0xFFCC9FA5),
        secondary: Color(0xFFDAB8BB),
        onPrimary: Color(0xFF302126),
        text: Color(0xFFF3E8E9),
        muted: Color(0xFFC9B6BA),
        border: Color(0xFF4D3D42),
      ),
    ),
    ManifestPalette(
      id: 'olive',
      name: 'Olive Grove',
      description: 'Soft moss, warm ivory, and grounded green',
      light: ManifestThemeColors(
        background: Color(0xFFF3F4EC),
        surface: Color(0xFFFDFEF8),
        surfaceVariant: Color(0xFFE8EBDD),
        primary: Color(0xFF7C8561),
        secondary: Color(0xFF9A9F79),
        onPrimary: Color(0xFFFFFFFF),
        text: Color(0xFF3B402E),
        muted: Color(0xFF737966),
        border: Color(0xFFDDE1D2),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF1B1E15),
        surface: Color(0xFF282C20),
        surfaceVariant: Color(0xFF353A2A),
        primary: Color(0xFFB4BD8A),
        secondary: Color(0xFFC9D0A7),
        onPrimary: Color(0xFF212518),
        text: Color(0xFFEEF0E2),
        muted: Color(0xFFBAC0A5),
        border: Color(0xFF474D39),
      ),
    ),
    ManifestPalette(
      id: 'night',
      name: 'Still After Dark',
      description: 'Deep forest, soft charcoal, and moonlit sage',
      darkOnly: true,
      light: ManifestThemeColors(
        background: Color(0xFF141B1D),
        surface: Color(0xFF1F292C),
        surfaceVariant: Color(0xFF2B373A),
        primary: Color(0xFFA4B7A7),
        secondary: Color(0xFFB7C6B9),
        onPrimary: Color(0xFF17201A),
        text: Color(0xFFE6ECE8),
        muted: Color(0xFFB2BFBA),
        border: Color(0xFF3C494C),
      ),
      dark: ManifestThemeColors(
        background: Color(0xFF141B1D),
        surface: Color(0xFF1F292C),
        surfaceVariant: Color(0xFF2B373A),
        primary: Color(0xFFA4B7A7),
        secondary: Color(0xFFB7C6B9),
        onPrimary: Color(0xFF17201A),
        text: Color(0xFFE6ECE8),
        muted: Color(0xFFB2BFBA),
        border: Color(0xFF3C494C),
      ),
    ),
  ];

  static List<String> get paletteIds =>
      palettes.map((palette) => palette.id).toList(growable: false);

  static ManifestPalette paletteFor(String id) => palettes
      .firstWhere((palette) => palette.id == id, orElse: () => palettes.first);

  static ThemeData lightFor(String id) {
    final palette = paletteFor(id);
    return _buildTheme(
      palette.darkOnly ? palette.dark : palette.light,
      palette.darkOnly ? Brightness.dark : Brightness.light,
    );
  }

  static ThemeData darkFor(String id) =>
      _buildTheme(paletteFor(id).dark, Brightness.dark);

  static ThemeData _buildTheme(
      ManifestThemeColors colors, Brightness brightness) {
    final seeded = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      surface: colors.surface,
    );
    final scheme = seeded.copyWith(
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.secondary,
      onSecondary: colors.onPrimary,
      surface: colors.surface,
      onSurface: colors.text,
      surfaceContainerLowest: colors.surface,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.surfaceVariant,
      surfaceContainerHigh: colors.surfaceVariant,
      surfaceContainerHighest: colors.surfaceVariant,
      onSurfaceVariant: colors.muted,
      outline: colors.border,
      outlineVariant: colors.border,
      primaryContainer: colors.surfaceVariant,
      onPrimaryContainer: colors.text,
      secondaryContainer: colors.surfaceVariant,
      onSecondaryContainer: colors.text,
    );
    final baseText = ThemeData(brightness: brightness)
        .textTheme
        .apply(bodyColor: colors.text, displayColor: colors.text);

    TextStyle? editorial(TextStyle? style) =>
        style?.copyWith(fontFamily: 'serif');

    final textTheme = baseText.copyWith(
      displayLarge: editorial(baseText.displayLarge),
      displayMedium: editorial(baseText.displayMedium),
      displaySmall: editorial(baseText.displaySmall),
      headlineLarge: editorial(baseText.headlineLarge),
      headlineMedium: editorial(baseText.headlineMedium),
      headlineSmall: editorial(baseText.headlineSmall),
      titleLarge: editorial(baseText.titleLarge),
    );
    final borderRadius = BorderRadius.circular(16);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      fontFamily: 'sans-serif',
      primaryColor: colors.primary,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      cardColor: colors.surface,
      dividerColor: colors.border,
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colors.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        iconColor: colors.muted,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
      iconTheme: IconThemeData(color: colors.muted),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        hintStyle: TextStyle(color: colors.muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
    );
  }
}
