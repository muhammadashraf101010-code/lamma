// ============================================================
// لمّة — اختبارات بداية التطبيق وزر الرجوع:
// التطبيق بيفتح على الشاشة الرئيسية على طول (مفيش شاشة بداية
// خالص)، وزر رجوع النظام بيتحرك جوه اللعبة بس: في الرئيسية
// بيتبتلع بتنبيه صغير، ومن اللوبي بيرجع للرئيسية — عمره ما
// بيقفل التطبيق.
// ملحوظات بيئة الاختبار: بنركّب AppShell نفسه (نفس ويدجت
// بداية التطبيق الحقيقي) بثيم اختبار من غير GoogleFonts —
// لأن تحميل الخطوط من الشبكة ممنوع في الاختبارات وبيفشل
// بصوت عالي by design. وتحميل البنوك من الأصول بيحتاج زمن
// حقيقي، فبنجهّز التطبيق جوه runAsync وبعدين نكمل التفاعل
// في الزمن الوهمي العادي.
// ============================================================
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/main.dart';
import 'package:lamma/screens/home_screen.dart';
import 'package:lamma/screens/lobby_screen.dart';
import 'package:lamma/theme.dart';
import 'package:lamma/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نفس إعدادات LammaApp ما عدا الثيم: ألوان لمّة بس من غير
/// تحميل خطوط جوجل.
Widget _testApp() {
  const c = LammaColors.calm;
  return MaterialApp(
    title: 'لمّة',
    theme: ThemeData(
      extensions: const [c],
      scaffoldBackgroundColor: c.bg,
      colorScheme: ColorScheme.dark(
        primary: c.gold,
        onPrimary: c.goldInk,
        secondary: c.teal,
        onSecondary: c.fg,
        surface: c.surface,
        onSurface: c.fg,
        error: c.bad,
        onError: c.fg,
      ),
    ),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const AppShell(),
  );
}

/// بيفتح التطبيق وبيستنى لحد ما البنوك تتحمّل والرئيسية تظهر.
Future<void> pumpAppToHome(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(_testApp());
    await Future<void>.delayed(const Duration(milliseconds: 1500));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// تفريغ الشجرة وتصريف أي مؤقّتات عابرة (تنبيهات الشاشة).
Future<void> tearDownApp(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VoiceLines.instance = VoiceLines();
    Sfx.instance.muted = true; // من غير أي تشغيل صوت فعلي في الاختبارات
    // قناة أحداث audioplayers العامة: من غير تنفيذ منصة، تفعيل
    // الاستماع لها بيرمي خطأ غير مقصود — بنسجّل لها رد فاضي.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers.global/events'),
          (call) async => null,
        );
  });

  testWidgets('التطبيق بيفتح على الرئيسية على طول — مفيش شاشة بداية', (
    tester,
  ) async {
    await pumpAppToHome(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    // نصوص شاشة البداية القديمة مش موجودة في أي حتة
    expect(find.text('يرحب بكم'), findsNothing);
    expect(find.text('الحاج أبو وتين'), findsNothing);

    await tearDownApp(tester);
  });

  testWidgets('زر نطق الجمل فوق على الشمال في الرئيسية وبيبدّل', (
    tester,
  ) async {
    await pumpAppToHome(tester);

    final toggle = find.byKey(const ValueKey('voice-lines-toggle'));
    expect(toggle, findsOneWidget);
    expect(
      find.descendant(of: toggle, matching: find.text('🔊')),
      findsOneWidget,
    );
    final topLeft = tester.getTopLeft(toggle);
    expect(topLeft.dx, lessThan(90)); // أقصى الشمال فعليًا
    expect(topLeft.dy, lessThan(90)); // فوق خالص

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(VoiceLines.instance.enabled, isFalse);
    expect(
      find.descendant(of: toggle, matching: find.text('🔇')),
      findsOneWidget,
    );

    await tearDownApp(tester);
  });

  testWidgets('زر الرجوع في الرئيسية بيتبتلع بتنبيه — التطبيق ما بيقفلش', (
    tester,
  ) async {
    await pumpAppToHome(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // لسه في الرئيسية، والتنبيه الصغير ظهر
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('انت في الشاشة الرئيسية 🏠'), findsOneWidget);

    await tearDownApp(tester);
  });

  testWidgets('زر الرجوع من اللوبي بيرجع للرئيسية جوه اللعبة', (tester) async {
    await pumpAppToHome(tester);

    // دخول الوضع التجريبي بيودّي للوبي
    // (بنستهدف الزر نفسه: زرار التدرج الشبحي بتاع الرئيسية)
    final demoButton = find.widgetWithText(
      GradientButton,
      'جرّب لوحدك الأول — مع روبوتات',
    );
    // الزر تحت آخر الشاشة: بنقرّبه للعرض (scrollUntilVisible
    // بيتلخبط هنا عشان في أكتر من Scrollable في الشاشة).
    await tester.ensureVisible(demoButton);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(demoButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LobbyScreen), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);

    // رجوع النظام: خروج نضيف من الغرفة ورجوع للرئيسية
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LobbyScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tearDownApp(tester);
  });
}
