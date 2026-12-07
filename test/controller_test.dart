// ============================================================
// لمّة — اختبارات تحكم المضيف اليدوي في مراحل اللعبة:
// الكشف شرطه الوحيد اكتمال الإجابات (الكل جاوب فعليًا) وبيتاح
// في نفس لحظة آخر إجابة؛ انتهاء الوقت لوحده ما بيكشفش أبدًا —
// هو بس بيقفل اللي ما جاوبوش «من غير إجابة» (صفر نقطة) فتكتمل
// المجموعة. الكشف ما بينقلش للترتيب لوحده، وزرار الجولة
// الأخيرة بيودّي للمنصة. بتتجرّب في الوضع التجريبي (المضيف
// المحلي + بوتات) بساعة وهمية (fakeAsync) للتوقيتات الحتمية.
// ============================================================
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/data/banks.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/game/engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

QuestionBanks makeBanks() => QuestionBanks(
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

GameController demoController(int seed) {
  final c = GameController(rng: Random(seed));
  c.banks = makeBanks();
  c.startDemo();
  return c;
}

/// بيبدأ لعبة تجريبية وبيوصل لأول سؤال.
void toFirstQuestion(FakeAsync async, GameController c, GameSettings s) {
  c.startGame(s);
  async.flushMicrotasks();
  expect(c.gameState?['phase'], 'getready');
  async.elapse(const Duration(milliseconds: 2400));
  expect(c.gameState?['phase'], 'question');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Sfx.instance.muted = true; // من غير أي تشغيل صوت فعلي في الاختبارات
  });

  group('تحكم المضيف اليدوي في المراحل', () {
    test('السؤال ما بيكشفش لوحده حتى لو الكل جاوب والوقت خلص', () {
      fakeAsync((async) {
        final c = demoController(11);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 2, seconds: 20, mix: 'mcq'),
        );

        // المضيف جاوب، ولسه الشرط ما اكتملش: الكشف المبكر مرفوض
        c.answer(0);
        expect(c.canHostReveal, isFalse);
        c.hostReveal();
        expect(c.gameState?['phase'], 'question');

        // بنعدّي أوقات البوتات والعدّاد كله وزيادة: برضه مفيش كشف
        // تلقائي (سلوك النسخة القديمة كان بيقفل بعد 600ms من اكتمال
        // الإجابات أو عند انتهاء الوقت، وبيعرض الترتيب بعد 7 ثواني)
        async.elapse(const Duration(seconds: 40));
        expect(c.metaAnswered, c.metaTotal);
        expect(c.canHostReveal, isTrue);
        expect(c.gameState?['phase'], 'question');

        // الكشف بيحصل بضغطة المضيف بس، وبيفضل ثابت من غير ترتيب تلقائي
        c.hostReveal();
        expect(c.gameState?['phase'], 'reveal');
        async.elapse(const Duration(seconds: 30));
        expect(c.gameState?['phase'], 'reveal');

        // الترتيب بضغطة المضيف، وبيفضل ثابت من غير سؤال تلقائي
        c.hostShowBoard();
        expect(c.gameState?['phase'], 'board');
        async.elapse(const Duration(seconds: 10));
        expect(c.gameState?['phase'], 'board');
        c.dispose();
      });
    });

    test('الكشف بيتاح في نفس لحظة آخر إجابة — من غير ما الوقت يخلص', () {
      fakeAsync((async) {
        final c = demoController(21);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        // البوتات الخمسة بيجاوبوا قبل الـdeadline بكتير (أقصى تأخير
        // ~18.5 ثانية)، فعند 19 ثانية هم خلّصوا والوقت لسه شغال
        async.elapse(const Duration(seconds: 19));
        expect(c.questionTimeUp, isFalse);
        expect(c.metaAnswered, c.metaTotal - 1); // المضيف بس اللي ناقص
        expect(c.canHostReveal, isFalse);

        // إجابة المضيف هي آخر إجابة: الزر بيبقى متاح في نفس
        // اللحظة اللي اتسجلت فيها، من غير أي انتظار
        c.answer(0);
        expect(c.metaAnswered, c.metaTotal);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        expect(c.gameState?['phase'], 'reveal');
        c.dispose();
      });
    });

    test('انتهاء الوقت لوحده ما بيكشفش: اللي ما جاوبش بيتقفل من غير إجابة', () {
      fakeAsync((async) {
        final c = demoController(22);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        // المضيف نفسه مش هيجاوب خالص؛ البوتات بتخلّص عند ~18.5s
        async.elapse(const Duration(seconds: 19));
        expect(c.metaAnswered, c.metaTotal - 1);
        expect(c.canHostReveal, isFalse);
        c.hostReveal();
        expect(c.gameState?['phase'], 'question');

        // عدّينا الـdeadline (20s) ولسه جوه سماحية القفل (+400ms):
        // الوقت خلص رسميًا، وبرضه مفيش كشف طول ما المجموعة ناقصة
        async.elapse(const Duration(milliseconds: 1200));
        expect(c.questionTimeUp, isTrue);
        expect(c.allAnswered, isFalse);
        expect(c.canHostReveal, isFalse);
        c.hostReveal();
        expect(c.gameState?['phase'], 'question');

        // بعد السماحية: المضيف اتقفل «من غير إجابة» فالمجموعة
        // اكتملت بالطريقة دي بس، والزر بقى متاح
        async.elapse(const Duration(milliseconds: 500));
        expect(c.metaAnswered, c.metaTotal);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        expect(c.gameState?['phase'], 'reveal');

        // واللي اتقفل من غير إجابة واخد صفر واختياره «لا إجابة» (-1)
        final results = c.gameState?['results'] as List<dynamic>;
        final mine = results.firstWhere((r) => r['id'] == c.me!.id);
        expect(mine['gain'], 0);
        expect(mine['choice'], -1);
        expect(mine['correct'], isFalse);
        c.dispose();
      });
    });

    test('زرار الجولة الأخيرة في الترتيب بيودّي للمنصة والألقاب', () {
      fakeAsync((async) {
        final c = demoController(12);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 2, seconds: 20, mix: 'mcq'),
        );
        // الجولة الأولى: بنلعبها لحد الترتيب
        async.elapse(const Duration(seconds: 40));
        c.hostReveal();
        c.hostShowBoard();
        expect(c.gameState?['phase'], 'board');
        expect(c.gameState?['isLast'], isFalse);

        // زرار «السؤال اللي بعده» بيودّي للاستعداد ثم السؤال التالي
        c.hostNext();
        expect(c.gameState?['phase'], 'getready');
        async.elapse(const Duration(milliseconds: 1700));
        expect(c.gameState?['phase'], 'question');
        expect(c.gameState?['index'], 1);

        // الجولة الأخيرة: نفس التظبيط لحد الترتيب
        async.elapse(const Duration(seconds: 40));
        expect(c.gameState?['phase'], 'question');
        c.hostReveal();
        c.hostShowBoard();
        expect(c.gameState?['phase'], 'board');
        expect(c.gameState?['isLast'], isTrue);

        // زرار «النتيجة النهائية» بيودّي للمنصة
        c.hostNext();
        expect(c.gameState?['phase'], 'podium');
        expect(c.screen, AppScreen.podium);
        expect(c.gameState?['awards'], isA<List>());
        expect(c.gameState?['standings'], isA<List>());
        c.dispose();
      });
    });

    test('جولة التصويت بتتظبط بنفس أزرار المضيف لحد المنصة', () {
      fakeAsync((async) {
        final c = demoController(4);
        // التصويت اتلغى من التوليد — بنحقن جولة تصويت مباشرة عشان
        // نفضل مختبرين كود معالجتها النايم (نفس فكرة setQuestions في الويب)
        c.debugRoundsOverride = [
          RoundDef.forVote(makeBanks().mostLikely[0]),
        ];
        toFirstQuestion(async, c, const GameSettings(count: 1, mix: 'mixed'));
        expect(c.gameState?['roundType'], 'vote');

        c.answer(c.me!.id); // التصويت لنفسي مسموح
        async.elapse(const Duration(seconds: 30));
        expect(c.metaAnswered, c.metaTotal);
        expect(c.gameState?['phase'], 'question');
        c.hostReveal();
        expect(c.gameState?['phase'], 'reveal');
        async.elapse(const Duration(seconds: 20));
        expect(c.gameState?['phase'], 'reveal');
        c.hostShowBoard();
        expect(c.gameState?['phase'], 'board');
        expect(c.gameState?['isLast'], isTrue);
        c.hostNext();
        expect(c.gameState?['phase'], 'podium');
        c.dispose();
      });
    });

    test('المختلط: كل الأنواع (بما فيها المعضلة) واقفة على زرار المضيف', () {
      fakeAsync((async) {
        final c = demoController(9);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 5, seconds: 20, mix: 'mixed'),
        );
        final seenTypes = <String?>[];
        for (var round = 0; round < 5; round++) {
          expect(c.gameState?['phase'], 'question');
          seenTypes.add(c.gameState?['roundType']?.toString());
          // بنعدّي وقت الجولة كله وزيادة: المرحلة ثابتة لحد ضغطة المضيف
          async.elapse(const Duration(seconds: 45));
          expect(c.gameState?['phase'], 'question');
          c.hostReveal();
          expect(c.gameState?['phase'], 'reveal');
          c.hostShowBoard();
          expect(c.gameState?['phase'], 'board');
          c.hostNext();
          if (round < 4) {
            expect(c.gameState?['phase'], 'getready');
            async.elapse(const Duration(milliseconds: 1700));
          }
        }
        expect(c.gameState?['phase'], 'podium');
        expect(seenTypes, ['mcq', 'mcq', 'dilemma', 'mcq', 'dilemma']);
        c.dispose();
      });
    });

    test('الإجابة بعد انتهاء الوقت بتترفض', () {
      fakeAsync((async) {
        final c = demoController(6);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        async.elapse(const Duration(seconds: 25)); // الوقت خلص من 5 ثواني
        c.answer(1);
        expect(c.myChoice, isNull);
        expect(c.gameState?['phase'], 'question');
        c.dispose();
      });
    });

    test('أزرار المراحل الغلط ما بتعملش حاجة', () {
      fakeAsync((async) {
        final c = demoController(7);
        toFirstQuestion(
          async,
          c,
          const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        // في مرحلة السؤال: «عرض الترتيب» و«التالي» ملهمش تأثير
        c.hostShowBoard();
        c.hostNext();
        expect(c.gameState?['phase'], 'question');
        async.elapse(const Duration(seconds: 40));
        c.hostReveal();
        expect(c.gameState?['phase'], 'reveal');
        // في مرحلة الكشف: «التالي» لسه مش شغال (الترتيب الأول)
        c.hostNext();
        expect(c.gameState?['phase'], 'reveal');
        c.dispose();
      });
    });
  });
}
