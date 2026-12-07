// ============================================================
// لمّة — اختبارات إصلاحات الاعتمادية (مرآة نسخة الويب):
// ١) مراقب وصول إجابة الضيف: إعادة إرسال مجدولة لحد ما المضيف
//    يأكد الوصول في meta (ids)، وبيقف عند التأكيد أو تغيّر
//    السؤال أو التصفير.
// ٢) منع اللاعبين الأشباح: معرّف ثابت طول الجلسة لكل محاولات
//    الدخول، تنضيف قايمة الحضور بالمعرّف، منع تكرار الإجابة
//    عند المضيف، وشيل اللي مش في الحضور عند بداية اللعبة.
// ============================================================
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/game/engine.dart';
import 'package:lamma/net/answer_watchdog.dart';
import 'package:lamma/net/room_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlayerInfo player(String id, String name) =>
    PlayerInfo(id: id, name: name, emoji: '🦁', color: '#d9a521');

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

  group('مراقب وصول الإجابة', () {
    test('بيععيد الإرسال في المواعيد المجدولة بنفس الاختيار والوقت', () {
      fakeAsync((async) {
        final sent = <(Object, int)>[];
        final w = AnswerWatchdog();
        w.arm(
          choice: 2,
          elapsedMs: 300,
          index: 1,
          canResend: () => true,
          resend: (c, ms) => sent.add((c, ms)),
        );
        expect(w.hasPending, isTrue);

        async.elapse(const Duration(milliseconds: 1999));
        expect(sent, isEmpty);
        async.elapse(const Duration(milliseconds: 1)); // +2s
        expect(sent, [(2, 300)]);
        async.elapse(const Duration(milliseconds: 2500)); // +4.5s
        expect(sent.length, 2);
        async.elapse(const Duration(seconds: 10)); // باقي المواعيد
        expect(sent.length, AnswerWatchdog.resendDelaysMs.length);
        expect(sent.every((s) => s == (2, 300)), isTrue);
      });
    });

    test('تأكيد المضيف في meta بيوقف إعادة الإرسال', () {
      fakeAsync((async) {
        var resends = 0;
        final w = AnswerWatchdog();
        w.arm(
          choice: 0,
          elapsedMs: 100,
          index: 0,
          canResend: () => true,
          resend: (_, _) => resends++,
        );
        async.elapse(const Duration(seconds: 2));
        expect(resends, 1);

        // ميتا فيها معرّفات تانية بس: لسه معلّقة
        w.checkMeta(['someone-else'], 'me-1');
        expect(w.hasPending, isTrue);
        // ميتا من مضيف قديم من غير ids أصلًا: لسه معلّقة
        w.checkMeta(null, 'me-1');
        expect(w.hasPending, isTrue);

        // الميتا اللي فيها معرّفي: الوصول اتأكد وكل حاجة بتقف
        w.checkMeta(['someone-else', 'me-1'], 'me-1');
        expect(w.hasPending, isFalse);
        async.elapse(const Duration(seconds: 30));
        expect(resends, 1);
      });
    });

    test('ما بيعيدش الإرسال لو الشرط اتلغى، وبيتصفّر مع سؤال جديد', () {
      fakeAsync((async) {
        var resends = 0;
        var current = true;
        final w = AnswerWatchdog();
        w.arm(
          choice: 'player-9',
          elapsedMs: 50,
          index: 3,
          canResend: () => current,
          resend: (_, _) => resends++,
        );
        current = false; // خرجنا من نفس السؤال
        async.elapse(const Duration(seconds: 20));
        expect(resends, 0);
        expect(w.hasPending, isTrue);

        // نفس رقم السؤال: لسه معلّقة — رقم مختلف: بتتلغي
        w.onQuestionIndex(3);
        expect(w.hasPending, isTrue);
        w.onQuestionIndex(4);
        expect(w.hasPending, isFalse);
      });
    });

    test('إجابة الضيف بتسلّح المراقب والخروج من الغرفة بيصفّره', () {
      fakeAsync((async) {
        final c = GameController(rng: Random(5));
        c.me = player('guest-1', 'ضيف');
        final nowMs = clock.now().millisecondsSinceEpoch;
        c.gameState = {
          'phase': 'question',
          'index': 2,
          'durationMs': 20000,
          'deadline': nowMs + 20000,
          'playerCount': 2,
        };
        expect(c.answerPending, isFalse);
        c.answer(1);
        expect(c.myChoice, 1);
        expect(c.answerPending, isTrue);

        // مواعيد إعادة الإرسال بتعدي من غير أي مشكلة (مفيش قناة
        // مفتوحة في الاختبار فالإرسال نفسه بيعدي بصمت)
        async.elapse(const Duration(seconds: 16));
        expect(c.answerPending, isTrue);

        c.leaveRoom();
        expect(c.answerPending, isFalse);
        async.flushMicrotasks();
        c.dispose();
      });
    });
  });

  group('منع اللاعبين الأشباح', () {
    test('تنضيف الحضور: لاعب واحد لكل معرّف وآخر نسخة بتكسب', () {
      final roster = RoomService.dedupeRoster([
        player('a', 'الاسم القديم'),
        player('b', 'بيسو'),
        player('a', 'الاسم الجديد'),
        player('', 'شبح من غير معرّف'),
        player('b', 'بيسو'),
      ]);
      expect(roster.length, 2);
      expect(roster.firstWhere((p) => p.id == 'a').name, 'الاسم الجديد');
      expect(roster.map((p) => p.id).toSet(), {'a', 'b'});
    });

    test('المضيف بيمنع تكرار إجابة نفس اللاعب وids الميتا مكتملة', () {
      final e = GameEngine();
      e.syncPlayers([player('a', 'أ'), player('b', 'ب'), player('c', 'ج')]);
      e.startRound(const []);
      expect(e.collectAnswer('a', 1, 100, 20000), isTrue);
      // نفس اللاعب بيبعت تاني (إعادة إرسال المراقب): بيترفض
      expect(e.collectAnswer('a', 2, 100, 20000), isFalse);
      // لاعب مش في اللعبة أصلًا: بيترفض
      expect(e.collectAnswer('ghost', 0, 100, 20000), isFalse);
      expect(e.answeredIds, ['a']);

      // قفل اللي ما جاوبوش عند انتهاء الوقت بيكمّل ids
      expect(e.closeUnanswered(), 2);
      expect(e.answeredIds.toSet(), {'a', 'b', 'c'});
      expect(e.completedCount, 3);
    });

    test('بداية اللعبة بتشيل أي لاعب مش في الحضور الحالي', () {
      final e = GameEngine();
      e.syncPlayers([
        player('a', 'أ'),
        player('ghost', 'شبح'),
        player('c', 'ج'),
      ]);
      e.players['a']!.score = 700;
      e.prunePlayers({'a', 'c'});
      expect(e.players.keys.toSet(), {'a', 'c'});
      // اللي فضلوا محتفظين بحالتهم
      expect(e.players['a']!.score, 700);
    });

    test('المعرّف ثابت: كل محاولات الدخول الفاشلة بنفس المعرّف', () {
      fakeAsync((async) {
        final c = GameController(rng: Random(3));
        String? attempt(void Function() start) {
          var done = false;
          start();
          // المحاولة بتفشل في الاختبارات (مفيش Supabase مهيّأ)
          // بعد محاولة تانية تلقائية — بنعدّي وقتها كله
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 3));
          async.flushMicrotasks();
          done = true;
          expect(done, isTrue);
          expect(c.busy, isFalse);
          expect(c.screen, AppScreen.home);
          return c.me?.id;
        }

        final id1 = attempt(() => c.createRoom('محمد', '🦁', '#d9a521'));
        final id2 = attempt(() => c.createRoom('محمد', '🦁', '#d9a521'));
        final id3 = attempt(
          () => c.joinRoom('ABC123', 'محمد', '🦁', '#d9a521'),
        );
        expect(id1, isNotNull);
        expect(id1!.isNotEmpty, isTrue);
        // نفس المعرّف في كل مرة: إعادة المحاولة بتستبدل الحضور
        // القديم بدل ما تسيب شبح بنفس الاسم في الغرفة
        expect(id2, id1);
        expect(id3, id1);
        c.dispose();
      });
    });
  });
}
