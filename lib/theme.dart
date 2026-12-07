// ============================================================
// لمّة — الثيم: نفس قيم نسخة الويب بالحرف (style.css :root)
// بني دافي، ذهبي شمبين #dec288، وكريمي — مفيش ألوان صارخة
// ولا أحمر/بنفسجي عالي، ومفيش أي رموز رمضانية: ليلة عيلة دافية
// تنفع طول السنة. الأسطح شفافة زي الويب (كريمي فوق البني)
// عشان شبكة الخلفية الحية تبان من تحتها زي المتصفح بالظبط.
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
    required this.choiceGradientEnds,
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

  /// نهايات تدرّجات بلاطات الاختيارات (بداياتها في [choiceColors]) —
  /// نفس أزواج linear-gradient(150deg, …) بتاعة الويب c0..c3.
  final List<Color> choiceGradientEnds;

  static const calm = LammaColors(
    bg: Color(0xFF251A11), // --bg
    surface: Color(0x0DFFEECD), // rgba(255,238,205,0.05)
    surface2: Color(0x17FFEECD), // rgba(255,238,205,0.09)
    line: Color(0x26DEC288), // rgba(222,194,136,0.15)
    fg: Color(0xFFFBF3E1), // --text
    muted: Color(0xFFD3BF9D), // --muted
    gold: Color(0xFFDEC288), // --gold
    goldDeep: Color(0xFFB08D4F), // --gold-2
    goldInk: Color(0xFF3A2503), // نص زرار الدهب في الويب
    teal: Color(0xFF357A6B), // --teal
    ok: Color(0xFF93C572), // --green
    bad: Color(0xFFDD5F43), // --red
    choiceColors: [
      Color(0xFFBB5F3A), // c0 بداية التدرج الطيني
      Color(0xFF35806F), // c1 بداية التدرج الأخضر المزرق
      Color(0xFFCFA63E), // c2 بداية التدرج الخردلي
      Color(0xFF7D8F3D), // c3 بداية التدرج الزيتوني
    ],
    choiceGradientEnds: [
      Color(0xFF9C4A28), // c0 نهاية
      Color(0xFF276355), // c1 نهاية
      Color(0xFFA98534), // c2 نهاية
      Color(0xFF61702C), // c3 نهاية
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
    List<Color>? choiceGradientEnds,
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
      choiceGradientEnds: choiceGradientEnds ?? this.choiceGradientEnds,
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
      choiceGradientEnds: [
        for (var i = 0; i < choiceGradientEnds.length; i++)
          Color.lerp(choiceGradientEnds[i], other.choiceGradientEnds[i], t)!,
      ],
    );
  }
}

/// تدرّج بلاطة اختيار برقمها — نفس linear-gradient(150deg, …)
/// بتاع الويب (اتجاه مائل لتحت يمين شوية).
LinearGradient choiceGradient(LammaColors c, int index) {
  final i = index % c.choiceColors.length;
  return LinearGradient(
    begin: const Alignment(-0.45, -1),
    end: const Alignment(0.45, 1),
    colors: [c.choiceColors[i], c.choiceGradientEnds[i]],
  );
}

/// تدرّج زرار الدهب الأساسي في الويب: linear-gradient(135deg, gold, gold-2).
const goldGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFDEC288), Color(0xFFB08D4F)],
);

/// تدرّج زرار الويب الأساسي (الأخضر المزرق):
/// linear-gradient(135deg, #357a6b, #26594d).
const tealGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF357A6B), Color(0xFF26594D)],
);

/// تدرّج زرار الخطر في الويب: linear-gradient(135deg, #bb5f3a, #9c4a28).
const dangerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFBB5F3A), Color(0xFF9C4A28)],
);

/// تدرّج اسم اللعبة في الويب: linear-gradient(120deg, #fff8ea, gold, gold-2).
const logoGradient = LinearGradient(
  begin: Alignment(-1, -0.3),
  end: Alignment(1, 0.3),
  colors: [Color(0xFFFFF8EA), Color(0xFFDEC288), Color(0xFFB08D4F)],
  stops: [0.2, 0.55, 0.85],
);

/// تدرّجات درجات المنصة في الويب (180deg من فوق لتحت).
const podiumGradients = <int, LinearGradient>{
  1: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFDEC288), Color(0xFFB08D4F)],
  ),
  2: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEAD9BD), Color(0xFFB3A284)],
  ),
  3: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF0A35E), Color(0xFFB87333)],
  ),
};

extension LammaThemeX on BuildContext {
  LammaColors get lamma =>
      Theme.of(this).extension<LammaColors>() ?? LammaColors.calm;
}

/// اسم عيلة خط العناوين (Readex Pro) زي ما بيتحل جوّه
/// buildLammaTheme بالظبط — للعناصر اللي بتحتاج الخط بره
/// الثيم (أزرار الويب الشكل في widgets/common.dart).
String displayFontFamily() {
  try {
    return GoogleFonts.readexPro().fontFamily ?? 'Readex Pro';
  } catch (_) {
    return 'Readex Pro';
  }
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
  // أزرار الويب: radius 18 وارتفاع أدنى 54 (والـxl ‏62 في مواضعها).
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
  );
  return ThemeData(
    colorScheme: scheme,
    extensions: const [c],
    // شفاف: خلفية اللعبة الحية (LammaBackground) هي اللي بترسم
    // اللون الأساسي والشبكة والتوهج تحت كل الشاشات زي الويب.
    scaffoldBackgroundColor: Colors.transparent,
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
        borderRadius: BorderRadius.circular(22), // --radius في الويب
        side: BorderSide(color: c.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(c.gold),
        foregroundColor: WidgetStatePropertyAll(c.goldInk),
        minimumSize: const WidgetStatePropertyAll(Size(64, 54)),
        shape: WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface2),
        foregroundColor: WidgetStatePropertyAll(c.fg),
        side: WidgetStatePropertyAll(BorderSide(color: c.line)),
        minimumSize: const WidgetStatePropertyAll(Size(64, 54)),
        shape: WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c.gold, width: 1.6),
      ),
      labelStyle: TextStyle(color: c.muted),
      hintStyle: TextStyle(color: c.muted),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: TextStyle(color: c.fg, fontSize: 15),
    ),
    // تنبيهات الويب (.toast): بني غامق #38220f بإطار دهبي وradius 16.
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF38220F),
      contentTextStyle: TextStyle(color: c.fg, fontSize: 16),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.gold),
      ),
      elevation: 16,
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
