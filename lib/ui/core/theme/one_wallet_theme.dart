import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';

enum BookMoodTint {
  midnightBlue(
    'midnight_blue',
    'Midnight',
    Color(0xFF1B3054),
    Color(0xFF0E182B),
    Color(0xFFDCE7F7),
    Color(0xFFEDF2FA),
  ),
  obsidian(
    'obsidian',
    'Obsidian',
    Color(0xFF23252A),
    Color(0xFF121316),
    Color(0xFFE3E6EC),
    Color(0xFFF1F3F6),
  ),
  forest(
    'forest',
    'Forest',
    Color(0xFF193022),
    Color(0xFF0E1A13),
    Color(0xFFD9EDE1),
    Color(0xFFEDF6F0),
  ),
  plum(
    'plum',
    'Plum',
    Color(0xFF261B38),
    Color(0xFF140E1E),
    Color(0xFFE8DFF7),
    Color(0xFFF4EFFB),
  ),
  espresso(
    'espresso',
    'Espresso',
    Color(0xFF33281A),
    Color(0xFF1A140D),
    Color(0xFFF0E4D7),
    Color(0xFFF8F2EB),
  ),
  burgundy(
    'burgundy',
    'Burgundy',
    Color(0xFF361A26),
    Color(0xFF1B0D13),
    Color(0xFFF5DFE8),
    Color(0xFFFAF0F4),
  );

  const BookMoodTint(
    this.code,
    this.label,
    this.highlight,
    this.midtone,
    this.lightHighlight,
    this.lightMidtone,
  );
  final String code;
  final String label;
  final Color highlight;
  final Color midtone;
  final Color lightHighlight;
  final Color lightMidtone;

  Color highlightFor(bool isLight) => isLight ? lightHighlight : highlight;
  Color midtoneFor(bool isLight) => isLight ? lightMidtone : midtone;

  /// Vivid mood-matched accent for calendar heatmap & indicators.
  Color accentFor(bool isLight) {
    return switch (this) {
      BookMoodTint.midnightBlue =>
        isLight ? const Color(0xFF256CE0) : const Color(0xFF4F96FF),
      BookMoodTint.obsidian =>
        isLight ? const Color(0xFF475569) : const Color(0xFF94A3B8),
      BookMoodTint.forest =>
        isLight ? const Color(0xFF1A9E5B) : const Color(0xFF34C776),
      BookMoodTint.plum =>
        isLight ? const Color(0xFF7C44D6) : const Color(0xFFA77BFF),
      BookMoodTint.espresso =>
        isLight ? const Color(0xFF9C6631) : const Color(0xFFD19756),
      BookMoodTint.burgundy =>
        isLight ? const Color(0xFFB83B68) : const Color(0xFFE56490),
    };
  }

  static BookMoodTint fromCode(String? code) {
    for (final m in BookMoodTint.values) {
      if (m.code == code) return m;
    }
    return BookMoodTint.midnightBlue;
  }
}

class OneWalletColors {
  static const Color bgPitch = Color(0xFF050506);
  static const Color bgCanvas = Color(0xFF0B0C0E);
  static const Color bgCanvasSoft = Color(0xFF0E0F12);
  static const Color bgSurface = Color(0xCC121418);
  static const Color bgSurfaceSolid = Color(0xFF141518);
  static const Color bgSurfaceElevated = Color(0xFF1C1E23);
  static const Color bgEditor = Color(0xFF0C0D10);

  static const Color hairline = Color(0x14FFFFFF);
  static const Color hairlineSubtle = Color(0x0DFFFFFF);
  static const Color borderSubtle = hairline;

  static const Color textPrimary = Color(0xFFF4F5F7);
  static const Color textSecondary = Color(0xFF9398A2);
  static const Color textMuted = Color(0xFF6B707A);

  static const Color accentStarBlue = Color(0xFF5AA9FF);
  static const Color accentStarDeep = Color(0xFF3B82F6);
  static const Color inkOnAccent = Color(0xFF070A10);

  static const Color walletCash = Color(0xFF34C759);
  static const Color walletDigital = Color(0xFF3B82F6);

  static const Color statusWarn = Color(0xFFEAB308);
  static const Color statusError = Color(0xFFEF4444);
}

/// Brightness-aware palette so every OneWallet screen adapts cleanly to Dark & Light modes.
class OneWalletPalette {
  const OneWalletPalette({
    required this.isLight,
    required this.bgPitch,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceSolid,
    required this.bgSurfaceElevated,
    required this.bgEditor,
    required this.bgPill,
    required this.bgGlassCard,
    required this.iconCircleBg,
    required this.hairline,
    required this.hairlineSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentBlue,
    required this.walletCash,
    required this.walletDigital,
    required this.dotEmpty,
  });

  final bool isLight;
  final Color bgPitch;
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSurfaceSolid;
  final Color bgSurfaceElevated;
  final Color bgEditor;
  final Color bgPill;
  final Color bgGlassCard;
  final Color iconCircleBg;
  final Color hairline;
  final Color hairlineSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentBlue;
  final Color walletCash;
  final Color walletDigital;
  final Color dotEmpty;

  static const dark = OneWalletPalette(
    isLight: false,
    bgPitch: OneWalletColors.bgPitch,
    bgCanvas: OneWalletColors.bgCanvas,
    bgSurface: OneWalletColors.bgSurface,
    bgSurfaceSolid: OneWalletColors.bgSurfaceSolid,
    bgSurfaceElevated: OneWalletColors.bgSurfaceElevated,
    bgEditor: OneWalletColors.bgEditor,
    bgPill: Color(0x45060709),
    bgGlassCard: Color(0x6607090D),
    iconCircleBg: Color(0x1EFFFFFF),
    hairline: OneWalletColors.hairline,
    hairlineSubtle: OneWalletColors.hairlineSubtle,
    textPrimary: OneWalletColors.textPrimary,
    textSecondary: OneWalletColors.textSecondary,
    textMuted: OneWalletColors.textMuted,
    accentBlue: OneWalletColors.accentStarBlue,
    walletCash: OneWalletColors.walletCash,
    walletDigital: OneWalletColors.walletDigital,
    dotEmpty: Color(0x1FFFFFFF),
  );

  static const light = OneWalletPalette(
    isLight: true,
    bgPitch: Color(0xFFEFF2F7),
    bgCanvas: Color(0xFFF6F8FC),
    bgSurface: Color(0xDBFFFFFF),
    bgSurfaceSolid: Color(0xFFFFFFFF),
    bgSurfaceElevated: Color(0xFFEDF0F6),
    bgEditor: Color(0xFFF1F4F9),
    bgPill: Color(0xB8FFFFFF),
    bgGlassCard: Color(0xCCFFFFFF),
    iconCircleBg: Color(0x140E1726),
    hairline: Color(0x1F0F172A),
    hairlineSubtle: Color(0x120F172A),
    textPrimary: Color(0xFF0E131D),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    accentBlue: Color(0xFF1D6CE0),
    walletCash: Color(0xFF16A34A),
    walletDigital: Color(0xFF2563EB),
    dotEmpty: Color(0x1C0F172A),
  );

  static OneWalletPalette of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.light ? light : dark;
  }
}

class OneWalletTheme {
  static const String fontFamily = 'OneUISans';

  static ThemeData build({bool isLight = false}) {
    final p = isLight ? OneWalletPalette.light : OneWalletPalette.dark;

    final colorScheme = isLight
        ? ColorScheme.light(
            primary: p.textPrimary,
            onPrimary: Colors.white,
            secondary: p.walletCash,
            onSecondary: Colors.white,
            surface: p.bgSurfaceSolid,
            onSurface: p.textPrimary,
            error: OneWalletColors.statusError,
            onError: Colors.white,
          )
        : const ColorScheme.dark(
            primary: OneWalletColors.textPrimary,
            onPrimary: OneWalletColors.bgPitch,
            secondary: OneWalletColors.walletCash,
            onSecondary: OneWalletColors.bgPitch,
            surface: OneWalletColors.bgSurfaceSolid,
            onSurface: OneWalletColors.textPrimary,
            error: OneWalletColors.statusError,
            onError: OneWalletColors.textPrimary,
          );

    final baseText = TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: p.textPrimary,
      ),
      displayMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: p.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: p.textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: p.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: p.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: p.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: p.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: p.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: p.textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isLight ? Brightness.light : Brightness.dark,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.bgCanvas,
      textTheme: baseText,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bgSurfaceSolid,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bgSurfaceSolid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.hairline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.bgSurfaceElevated,
        hintStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.textMuted,
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: p.hairline,
            width: 1,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isLight ? Colors.white : OneWalletColors.bgPitch;
          }
          return p.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isLight ? p.accentBlue : OneWalletColors.textPrimary;
          }
          return p.bgSurfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairlineSubtle,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight ? p.textPrimary : p.bgSurfaceElevated,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: isLight ? Colors.white : p.textPrimary,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static TextStyle tabularStyle(TextStyle base) {
    return base.copyWith(
      fontFamily: fontFamily,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Unified Samsung One UI-style rounded Solar Icons for all categories.
  static IconData iconForCategoryKey(String key) {
    switch (key) {
      case 'restaurant':
        return SolarIconsBold.chefHat;
      case 'cookie':
        return SolarIconsBold.donutBitten;
      case 'coffee':
        return SolarIconsBold.cupHot;
      case 'inventory':
        return SolarIconsBold.boxMinimalistic;
      case 'egg':
        return SolarIconsBold.bagHeart;
      case 'shopping_basket':
        return SolarIconsBold.cartLarge2;
      case 'fuel':
        return SolarIconsBold.gasStation;
      case 'commute':
        return SolarIconsBold.bus;
      case 'receipt_long':
        return SolarIconsBold.billList;
      case 'soap':
        return SolarIconsBold.cosmetic;
      case 'cleaning':
        return SolarIconsBold.broom;
      case 'medication':
        return SolarIconsBold.pills_2;
      case 'shopping_bag':
        return SolarIconsBold.bag3;
      case 'debt':
        return SolarIconsBold.handMoney;
      case 'installment':
        return SolarIconsBold.calendarMark;
      case 'investment':
        return SolarIconsBold.graphUp;
      case 'entertainment':
        return SolarIconsBold.gamepad;
      case 'education':
        return SolarIconsBold.squareAcademicCap;
      case 'family':
        return SolarIconsBold.heart;
      case 'tax':
        return SolarIconsBold.documentText;
      case 'travel':
        return SolarIconsBold.mapPoint;
      case 'electronics':
        return SolarIconsBold.smartphone;
      case 'income':
        return SolarIconsBold.wadOfMoney;
      case 'store':
        return SolarIconsBold.shop;
      default:
        return SolarIconsBold.tag;
    }
  }
}
