// ============================================================
// لمّة — اختبارات انحدار لعطل «الجمل ما بتتسمعش في التطبيق»:
// ١) إذن الإنترنت لازم يكون في الـmanifest الأساسي — غيابه في
//    نسخة الـrelease كان بيوقع تحميل مقاطع صوت المضيف قبل ما
//    تبدأ، والـfallback كان بيعدّي بصمت، فالنتيجة سكوت تام.
// ٢) مسار الديمو لحد الكشف: بانر اللاعب المحلي لازم يوصل
//    لخدمة النطق بنصه وبرقم الجملة العام — بنفس الطريقة اللي
//    بتحصل على جهاز المضيف وهو بيلعب لوحده مع الروبوتات.
// ============================================================
import 'dart:io';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/data/banks.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/game/engine.dart';
import 'package:lamma/screens/game_screen.dart';
import 'package:lamma/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة نطق وهمية بتسجّل كل نداء — بديل VoiceLines.instance
/// أثناء الاختبار (الحقل مصمم للاستبدال في الاختبارات).
class RecordingVoiceSpeaker implements VoiceLineSpeaker {
  final List<({String text, int? lineNo})> calls = [];

  @override
  bool get enabled => true;

  @override
  Future<void> init() async {}

  @override
  Future<void> setEnabled(bool value) async {}

  @override
  Future<void> speakLine(String text, {int? lineNo}) async {
    calls.add((text: text, lineNo: lineNo));
  }

  @override
  Future<void> stop() async {}
}

QuestionBanks _makeBanks() => QuestionBanks(
  mcq: [
    for (var i = 0; i < 20; i++)
      McqQuestion(
        id: 'q$i',
        category: 'معلومات عامة',
        q: 'سؤال $i',
        choices: const ['أ', 'ب', 'ج', 'د'],
        answer: 0,
      ),
  ],
  mostLikely: [
    for (var i = 0; i < 10; i++)
      MostLikelyPrompt(id: 'ml$i', prompt: 'مين أكتر حد $i'),
  ],
  dilemmas: [
    for (var i = 0; i < 10; i++)
      Dilemma(id: 'dl$i', q: 'تختار إيه؟', a: 'أ $i', b: 'ب $i'),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الـmanifest الأساسي فيه إذن الإنترنت (نسخة الـrelease)', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      manifest,
      contains('android.permission.INTERNET'),
      reason: 'من غير الإذن ده مقاطع الصوت ما بتتحمّلش في الـrelease',
    );
  });

  testWidgets('الديمو: جملة الكشف بتتنطق برقمها العام من بانر اللاعب', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Sfx.instance.muted = true; // من غير أي تشغيل صوت فعلي في الاختبارات
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers.global/events'),
          (call) async => null,
        );
    final speaker = RecordingVoiceSpeaker();
    VoiceLines.instance = speaker;

    final c = GameController(rng: Random(31));
    c.banks = _makeBanks();

    // قيادة الديمو الحقيقي لحد الكشف بزمن حقيقي (مؤقّتات
    // الاستعداد والروبوتات حقيقية جوه runAsync).
    await tester.runAsync(() async {
      c.startDemo();
      c.startGame(const GameSettings(count: 4, seconds: 2, mix: 'mixed'));
      // استنى مرحلة السؤال (بعد شاشة الاستعداد)
      for (var i = 0; i < 60 && c.gameState?['phase'] != 'question'; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(c.gameState?['phase'], 'question');
      c.answer(0); // الإجابة الصح في بنك الاختبار
      // استنى الروبوتات تجاوب عشان الكشف يتفتح
      for (var i = 0; i < 60 && !c.canHostReveal; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(c.canHostReveal, isTrue);
      c.hostReveal();
      expect(c.gameState?['phase'], 'reveal');
    });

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
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: GameScreen(controller: c),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // الجملة اتنطقت مرة واحدة: نص البانر نفسه، وبرقم عام من
    // بنك المديح (1..40) لأن الإجابة كانت صح.
    expect(speaker.calls, hasLength(1));
    expect(speaker.calls.single.text, isNotEmpty);
    expect(speaker.calls.single.lineNo, inInclusiveRange(1, 40));

    // تصريف المؤقّتات العابرة قبل ما نخلّص.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(milliseconds: 400));
    c.dispose();
  });
}
