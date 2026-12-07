// ============================================================
// لمّة — الثيم: ألوان هادية ودافية (طلب صريح من المضيف)
// بني دافي خافت، ذهبي شمبين مطفي، وكريمي — مفيش ألوان صارخة
// ولا أحمر/بنفسجي عالي، ومفيش أي رموز رمضانية: ليلة عيلة دافية
// تنفع طول السنة.
// ============================================================
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class LammaColors extends ThemeExtension<LammaColors> {
  const LammaColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.fg,
    required this.muted,
    required this.gold,
    required this.goldDeep,
    required this.goldInk,
    required this.teal,
    required this.ok,
    required this.bad,
    required this.choiceColors,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color line;
  final Color fg;
  final Color muted;
  final Color gold;
  final Color goldDeep;
  final Color goldInk;
  final Color teal;
  final Color ok;
  final Color bad;
  final List<Color> choiceColors;

  static const calm = LammaColors(
    bg: Color(0xFF221812),
    surface: Color(0xFF30221A),
    surface2: Color(0xFF3A2A20),
    line: Color(0xFF54402E),
    fg: Color(0xFFF1E6D2),
    muted: Color(0xFFB7A68D),
    gold: Color(0xFFC9A35C),
    goldDeep: Color(0xFFA37F3B),
    goldInk: Color(0xFF2C1E10),
    teal: Color(0xFF5E9184),
    ok: Color(0xFF7BA05B),
    bad: Color(0xFFB4654A),
    choiceColors: [
      Color(0xFFAE6C4C), // طيني هادي
      Color(0xFF5E9184), // أخضر مريمي هادي
      Color(0xFFBE9A44), // خردلي مطفي
      Color(0xFF7E8F52), // زيتوني هادي
    ],
  );

  @override
  LammaColors copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? line,
    Color? fg,
    Color? muted,
    Color? gold,
    Color? goldDeep,
    Color? goldInk,
    Color? teal,
    Color? ok,
    Color? bad,
    List<Color>? choiceColors,
  }) {
    return LammaColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      line: line ?? this.line,
      fg: fg ?? this.fg,
      muted: muted ?? this.muted,
      gold: gold ?? this.gold,
      goldDeep: goldDeep ?? this.goldDeep,
      goldInk: goldInk ?? this.goldInk,
      teal: teal ?? this.teal,
      ok: ok ?? this.ok,
      bad: bad ?? this.bad,
      choiceColors: choiceColors ?? this.choiceColors,
    );
  }

  @override
  LammaColors lerp(LammaColors? other, double t) {
    if (other == null) return this;
    return LammaColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      line: Color.lerp(line, other.line, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldDeep: Color.lerp(goldDeep, other.goldDeep, t)!,
      goldInk: Color.lerp(goldInk, other.goldInk, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
      choiceColors: [
        for (var i = 0; i < choiceColors.length; i++)
          Color.lerp(choiceColors[i], other.choiceColors[i], t)!,
      ],
    );
  }
}

extension LammaThemeX on BuildContext {
  LammaColors get lamma =>
      Theme.of(this).extension<LammaColors>() ?? LammaColors.calm;
}

ThemeData buildLammaTheme() {
  const c = LammaColors.calm;
  final scheme = ColorScheme.dark(
    primary: c.gold,
    onPrimary: c.goldInk,
    secondary: c.teal,
    onSecondary: c.fg,
    surface: c.surface,
    onSurface: c.fg,
    error: c.bad,
    onError: c.fg,
  );
  // خطوط جوجل: Readex Pro أساسي وIBM Plex Sans Arabic احتياطي.
  // بنبني TextTheme يدويًا بأنواع material_ui (google_fonts بيرجع
  // أنواع حزمة Flutter الأصلية فمش بتتوافق مع ثيم material_ui)،
  // وبناخد منه أسماء العائلات المسجلة بس — ولو التحميل فشل
  // الأسماء الافتراضية بتفضل والتطبيق بيكمل بخط النظام.
  var readexFamily = 'Readex Pro';
  var plexFamily = 'IBM Plex Sans Arabic';
  try {
    readexFamily = GoogleFonts.readexPro().fontFamily ?? readexFamily;
    plexFamily = GoogleFonts.ibmPlexSansArabic().fontFamily ?? plexFamily;
  } catch (_) {
    // خطوط جوجل اختيارية — التطبيق بيكمل بخط النظام.
  }
  TextStyle base(double size, FontWeight w, {double height = 1.5}) {
    return TextStyle(
      fontFamily: readexFamily,
      fontFamilyFallback: [plexFamily],
      fontSize: size,
      fontWeight: w,
      color: c.fg,
      height: height,
    );
  }

  final textTheme = TextTheme(
    displayLarge: base(34, FontWeight.w800, height: 1.25),
    displayMedium: base(28, FontWeight.w800, height: 1.25),
    displaySmall: base(25, FontWeight.w700, height: 1.3),
    headlineLarge: base(25, FontWeight.w700, height: 1.3),
    headlineMedium: base(22, FontWeight.w700, height: 1.35),
    headlineSmall: base(19, FontWeight.w600, height: 1.4),
    titleLarge: base(19, FontWeight.w600),
    titleMedium: base(16, FontWeight.w600),
    titleSmall: base(14, FontWeight.w600),
    bodyLarge: base(16, FontWeight.w400),
    bodyMedium: base(14.5, FontWeight.w400),
    bodySmall: base(12.5, FontWeight.w400),
    labelLarge: base(14, FontWeight.w600),
    labelMedium: base(12.5, FontWeight.w600),
    labelSmall: base(11.5, FontWeight.w600),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
  return ThemeData(
    colorScheme: scheme,
    extensions: const [c],
    scaffoldBackgroundColor: c.bg,
    useMaterial3: true,
    fontFamily: readexFamily,
    fontFamilyFallback: [plexFamily],
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.fg,
      elevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(c.gold),
        foregroundColor: WidgetStatePropertyAll(c.goldInk),
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        shape: WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface2),
        foregroundColor: WidgetStatePropertyAll(c.fg),
        side: WidgetStatePropertyAll(BorderSide(color: c.line)),
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        shape: WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.gold, width: 1.6),
      ),
      labelStyle: TextStyle(color: c.muted),
      hintStyle: TextStyle(color: c.muted),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: TextStyle(color: c.fg, fontSize: 15),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.surface2,
      contentTextStyle: TextStyle(color: c.fg, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerColor: c.line,
  );
}

/// تحويل لون hex من الويب (#rrggbb) إلى Color.
Color hexColor(String hex) {
  final clean = hex.replaceAll('#', '');
  final value = int.tryParse(clean, radix: 16) ?? 0x8A6D3B;
  return Color(0xFF000000 | value);
}
