// ============================================================
// لمّة — اختبارات كود الغرفة الجاهز في شاشة الإنشاء (الرئيسية):
// الكود بيتولّد أول ما المضيف يفتح الشاشة وبيفضل ثابت عشان
// يشاركه قبل ما يدخل، وزر «كود جديد» بيدوّره، وفتح الغرفة
// بيستخدم نفس الكود الجاهز مش كود لحظي، والخروج من الغرفة
// بيصفّره فالرجوع بيجهّز كود غيره. ونص المشاركة نفس نسخة
// الويب بالحرف. نفس مرآة الويب (pendingCode).
// ============================================================
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/data/lines.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/screens/home_screen.dart';
import 'package:lamma/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VoiceLines.instance = VoiceLines();
    Sfx.instance.muted = true; // من غير أي تشغيل صوت فعلي في الاختبارات
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers.global/events'),
          (call) async => null,
        );
  });

  group('كود الغرفة الجاهز', () {
    test('الكود الجاهز ٦ حروف من حروف الأكواد وبيفضل ثابت', () {
      final c = GameController(rng: Random(7));
      final code = c.ensurePendingCode();
      expect(code.length, 6);
      for (final ch in code.split('')) {
        expect(kCodeChars.contains(ch), isTrue);
      }
      // الاستدعاء المتكرر بيرجّع نفس الكود — المضيف شاركه خلاص
      expect(c.ensurePendingCode(), code);
      expect(c.pendingCode, code);
      c.dispose();
    });

    test('زر كود جديد بيدوّر الكود الجاهز', () {
      final c = GameController(rng: Random(42));
      final first = c.ensurePendingCode();
      c.refreshPendingCode();
      expect(c.pendingCode, isNot(first));
      expect(c.pendingCode!.length, 6);
      expect(c.ensurePendingCode(), c.pendingCode);
      c.dispose();
    });

    test('نص المشاركة نفس نسخة الويب بالحرف', () {
      expect(
        shareTextFor('ABC123'),
        'يلا نلعب لمّة 🎉\n'
        'كود الغرفة: ABC123\n'
        'افتحوا اللعبة ودوسوا «دخول الغرفة» واكتبوا الكود ده… مستنيكم في القعدة 😄',
      );
    });

    test('فتح الغرفة بيستخدم الكود الجاهز اللي اتشارك', () async {
      final c = GameController(rng: Random(3));
      final code = c.ensurePendingCode();
      // مفيش Supabase مهيّأ في الاختبارات فالدخول هيفشل برسالة
      // النت — بس كود الغرفة المتسجّل لازم يكون هو الكود الجاهز
      // نفسه، مش كود جديد اتولّد لحظة الضغط.
      await c.createRoom('محمد', '🦁', '#d9a521');
      expect(c.roomCode, code);
      expect(c.screen, AppScreen.home);
      c.dispose();
    });

    test('الخروج من الغرفة بيصفّر الكود الجاهز', () async {
      final c = GameController(rng: Random(11));
      final first = c.ensurePendingCode();
      c.startDemo();
      await c.leaveRoom();
      expect(c.pendingCode, isNull);
      // الرجوع للرئيسية بيجهّز كود جديد غير اللي فات
      final next = c.ensurePendingCode();
      expect(next.length, 6);
      expect(next, isNot(first));
      c.dispose();
    });

    testWidgets('الكود الجاهز ظاهر في الرئيسية وزر كود جديد بيغيّره', (
      tester,
    ) async {
      final c = GameController(rng: Random(5));
      const colors = LammaColors.calm;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: const [colors],
            scaffoldBackgroundColor: colors.bg,
            colorScheme: ColorScheme.dark(
              primary: colors.gold,
              onPrimary: colors.goldInk,
              secondary: colors.teal,
              onSecondary: colors.fg,
              surface: colors.surface,
              onSurface: colors.fg,
              error: colors.bad,
              onError: colors.fg,
            ),
          ),
          locale: const Locale('ar'),
          // نفس غلاف AppShell الحقيقي: الشاشة بتتبني من جديد مع
          // كل إشعار من المتحكم.
          home: ListenableBuilder(
            listenable: c,
            builder: (context, _) => HomeScreen(controller: c),
          ),
        ),
      );
      await tester.pump();

      final code = c.pendingCode;
      expect(code, isNotNull);
      expect(
        find.text('ده كود غرفتك — ابعته للعيلة من دلوقتي 👇'),
        findsOneWidget,
      );
      expect(find.text(code!), findsOneWidget);
      expect(find.text('📋 انسخ الكود'), findsOneWidget);
      expect(find.text('📤 شارك الكود'), findsOneWidget);

      final newCodeButton = find.widgetWithText(OutlinedButton, '🎲 كود جديد');
      await tester.ensureVisible(newCodeButton);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(newCodeButton);
      await tester.pump();
      expect(c.pendingCode, isNot(code));
      expect(find.text(c.pendingCode!), findsOneWidget);
      expect(find.text(code), findsNothing);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      c.dispose();
    });
  });
}
