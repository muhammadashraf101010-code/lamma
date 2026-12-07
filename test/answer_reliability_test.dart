// ============================================================
// لمّة — اختبارات موثوقية الإجابات (مرآة سيناريوهات هارنس
// الويب tests/answer_reliability.mjs بنفس الأرقام):
// ١) خط إجابات مرقّم برقم السؤال: إعادة إرسال قديمة ما تلوّثش
//    سؤال جديد، والإجابة من غير رقم (نسخ قديمة) بتتقبل.
// ٢) مؤقّت نهاية وقت قديم ما يقفلش السؤال اللي بعده.
// ٣) اللي يدخل بعد ما اللعبة بدأت = متفرج (مش لاعب، مش في
//    «الكل جاوب»، مش في النتائج) وبيترقّى لاعب في الجيم الجاي.
// ٤) «الكل جاوب» على اللاعبين النشطين بس: المفصول ما يعلّقش
//    الكشف.
// ٥) نظافة الضيف: الكشف بيصفّر الإجابة المعلّقة، وإعادة بث
//    نفس السؤال ما تفكّش اختيار مقفول.
// المضيف هنا متحكم حقيقي بنفس مسارات الشبكة (debug hooks)
// وضيوفه بيبعتوا بنفس حمولة البث — من غير Supabase فعلي.
// ============================================================
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/sfx.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/data/banks.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/game/engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlayerInfo player(String id, String name, {bool host = false}) => PlayerInfo(
  id: id,
  name: name,
  emoji: '🦁',
  color: '#d9a521',
  host: host,
);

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

final hostP = player('host', 'المضيف', host: true);
final g1P = player('g1', 'ضيف١');
final g2P = player('g2', 'ضيف٢');
final g3P = player('g3', 'ضيف٣');
final lateP = player('late', 'متأخر');

/// مضيف حقيقي بقايمة حضور معطاة، واصل لأول سؤال خلاص.
/// [rounds] اختياري: حقن جولات مباشرة (زي setQuestions في الويب) —
/// بقى ضروري لسيناريوهات التصويت بعد ما اتلغى من التوليد، عشان
/// نفضل مختبرين كود معالجته النايم.
GameController hostAtQuestion(
  FakeAsync async, {
  required List<PlayerInfo> roster,
  required GameSettings settings,
  int seed = 42,
  List<RoundDef>? rounds,
}) {
  final c = GameController(rng: Random(seed));
  c.banks = makeBanks();
  if (rounds != null) c.debugRoundsOverride = rounds;
  c.me = roster.firstWhere((p) => p.host);
  c.debugRoster(roster);
  c.startGame(settings);
  async.flushMicrotasks();
  expect(c.gameState?['phase'], 'getready');
  async.elapse(const Duration(milliseconds: 2400));
  expect(c.gameState?['phase'], 'question');
  return c;
}

/// إجابة ضيف بنفس حمولة بث «answer» الحقيقية (برقم السؤال).
void guestAnswer(
  GameController host,
  String pid,
  Object choice,
  int index, {
  int elapsedMs = 100,
}) {
  host.debugAnswerBroadcast({
    'playerId': pid,
    'choice': choice,
    'elapsedMs': elapsedMs,
    'index': index,
  });
}

/// من الكشف للترتيب للسؤال اللي بعده.
void toNextQuestion(FakeAsync async, GameController c) {
  c.hostShowBoard();
  expect(c.gameState?['phase'], 'board');
  c.hostNext();
  expect(c.gameState?['phase'], 'getready');
  async.elapse(const Duration(milliseconds: 1700));
  expect(c.gameState?['phase'], 'question');
}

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

  group('S1: تصويت — التسجيل والفرز والنقط', () {
    test('أصوات الأغلبية +300 والأقلية صفر والفرز صح', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P, g3P],
          settings: const GameSettings(count: 1, mix: 'mixed'),
          rounds: [RoundDef.forVote(makeBanks().mostLikely[0])],
        );
        // المضيف و ضيف١ و ضيف٢ بيصوّتوا لضيف١، وضيف٣ لضيف٢
        c.answer('g1');
        guestAnswer(c, 'g1', 'g1', 0);
        guestAnswer(c, 'g2', 'g1', 0);
        guestAnswer(c, 'g3', 'g2', 0);
        final e = c.debugEngine;
        expect(e.answers.length, 4);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        final st = c.gameState!;
        final tally = (st['tally'] as List).cast<Map<String, dynamic>>();
        expect(tally.firstWhere((t) => t['id'] == 'g1')['votes'], 3);
        expect(tally.firstWhere((t) => t['id'] == 'g2')['votes'], 1);
        expect(e.players['host']!.score, 300);
        expect(e.players['g1']!.score, 300);
        expect(e.players['g2']!.score, 300);
        expect(e.players['g3']!.score, 0);
        expect(e.players['g1']!.votesReceived, 3);
        c.dispose();
      });
    });
  });

  group('S3: مؤقّت نهاية وقت قديم ما يبوّظش السؤال اللي بعده', () {
    test('مؤقّت س١ بيضرب جوّه س٢ من غير ما يقفل حد', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 2, mix: 'mixed'),
          rounds: [
            RoundDef.forVote(makeBanks().mostLikely[0]),
            RoundDef.forVote(makeBanks().mostLikely[1]),
          ],
        );
        // س١ (تصويت، ١٥ ثانية): الكل صوّت على طول وكشفنا بسرعة
        c.answer('g1');
        guestAnswer(c, 'g1', 'g1', 0);
        guestAnswer(c, 'g2', 'host', 0);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        final e = c.debugEngine;
        expect(e.players['g1']!.score, 300); // أغلبية س١ (صوتين)
        // للترتيب ثم س٢ — بيبدأ قبل ما مؤقّت س١ يضرب (١٥.٤ث)
        toNextQuestion(async, c);
        expect(c.debugQuestionIndex, 1);
        // بنعدّي لحد بعد ما مؤقّت س١ القديم يضرب (عند ~١٧.٨ث من
        // بداية اللعبة) ولسه قبل مؤقّت س٢ (~١٩.٥ث)
        async.elapse(const Duration(seconds: 14));
        expect(e.noAnswerClosed, isEmpty);
        expect(e.answers, isEmpty);
        expect(c.canHostReveal, isFalse);
        // إجابات س٢ الحقيقية بتتسجل عادي وبتاخد نقطها
        c.answer('g1');
        guestAnswer(c, 'g1', 'g1', 1);
        guestAnswer(c, 'g2', 'host', 1);
        final a = e.answers['g1'];
        expect(a, isNotNull);
        expect(a!.choice, 'g1');
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        expect(e.players['g1']!.score, 600); // ٣٠٠ س١ + ٣٠٠ س٢
        expect(e.players['host']!.score, 600);
        expect(e.players['g2']!.score, 0);
        c.dispose();
      });
    });
  });

  group('S4: إعادة إرسال برقم سؤال قديم ما تلوّثش السؤال الجديد', () {
    test('الملوّثة بتتجاهل والحقيقية بتتسجل، ومن غير رقم بتتقبل', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 2, seconds: 20, mix: 'mcq'),
        );
        final e = c.debugEngine;
        // س١ (الصح = ٠): ضيف١ جاوب غلط (٢)، والباقي صح
        guestAnswer(c, 'g1', 2, 0);
        c.answer(0);
        guestAnswer(c, 'g2', 0, 0);
        expect(e.answers['g1']?.choice, 2);
        c.hostReveal();
        final g1AfterQ1 = e.players['g1']!.score;
        expect(g1AfterQ1, 0);
        toNextQuestion(async, c);
        expect(c.debugQuestionIndex, 1);
        // مراقب ضيف١ بيعيد إرسال إجابة س١ القديمة وهم في س٢
        guestAnswer(c, 'g1', 2, 0);
        expect(e.answers.containsKey('g1'), isFalse);
        // إجابة من غير رقم سؤال (نسخة قديمة): بتتقبل زي الويب
        c.debugAnswerBroadcast({
          'playerId': 'g2',
          'choice': 1,
          'elapsedMs': 100,
        });
        expect(e.answers['g2']?.choice, 1);
        // إجابة ضيف١ الحقيقية في س٢ (الصح = ٠)
        guestAnswer(c, 'g1', 0, 1);
        expect(e.answers['g1']?.choice, 0);
        c.answer(0);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        expect(e.players['g1']!.score, greaterThan(500));
        c.dispose();
      });
    });
  });

  group('S5: اللي يدخل بعد ما اللعبة بدأت = متفرج', () {
    test('مش لاعب ولا بيجاوب ولا في النتائج، وبيترقّى في اللوبي', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 1, mix: 'mixed'),
          rounds: [RoundDef.forVote(makeBanks().mostLikely[0])],
        );
        final e = c.debugEngine;
        // متأخر دخل الغرفة في نص الجيم
        c.debugRoster([hostP, g1P, g2P, lateP]);
        expect(e.players.containsKey('late'), isFalse);
        expect(e.spectators, contains('late'));

        // من ناحية المتأخر نفسه: الحالة بتقوله إنه متفرج
        final lateC = GameController(rng: Random(9));
        lateC.me = lateP;
        final qState = Map<String, dynamic>.from(c.gameState!);
        qState['spectators'] = ['late'];
        lateC.debugState(qState);
        expect(lateC.spectating, isTrue);
        lateC.answer('host'); // محاولة تصويت من المتفرج
        expect(lateC.myChoice, isNull);
        lateC.dispose();

        // ولو بعت إجابة للمضيف برضه ما بتتسجلش
        guestAnswer(c, 'late', 'host', 0);
        expect(e.answers.containsKey('late'), isFalse);

        // الكل جاوب بيتحقق من غير المتفرج (العدّاد ٣ بس)
        c.answer('g1');
        guestAnswer(c, 'g1', 'g1', 0);
        guestAnswer(c, 'g2', 'g1', 0);
        expect(c.metaTotal, 3);
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        final results = (c.gameState!['results'] as List)
            .cast<Map<String, dynamic>>();
        expect(results.any((r) => r['id'] == 'late'), isFalse);
        expect(c.gameState!['spectators'], contains('late'));

        // الرجوع للّوبي: المتفرج بيترقّى لاعب للجيم الجاي
        c.endRoundToLobby();
        expect(e.players.containsKey('late'), isTrue);
        expect(e.spectators, isEmpty);
        c.dispose();
      });
    });

    test('مزامنة المحرك: متفرج وهو شغال، لاعب وهو واقف', () {
      final e = GameEngine();
      e.syncPlayers([hostP, g1P]);
      expect(e.players.keys.toSet(), {'host', 'g1'});
      // اللعبة شغالة وحد جديد وصل: متفرج
      e.syncPlayers([hostP, g1P, lateP], running: true);
      expect(e.players.containsKey('late'), isFalse);
      expect(e.spectators, {'late'});
      // لاعب أصلي لسه لاعب، ومتفرج خرج من الغرفة بيتمسح
      e.syncPlayers([hostP, g1P], running: true);
      expect(e.players.keys.toSet(), {'host', 'g1'});
      expect(e.spectators, isEmpty);
      // متفرج وصل وهو شغال وبعدين اللعبة وقفت: بيترقّى
      e.syncPlayers([hostP, g1P, lateP], running: true);
      e.syncPlayers([hostP, g1P, lateP]);
      expect(e.players.containsKey('late'), isTrue);
      expect(e.spectators, isEmpty);
    });
  });

  group('S6: رجوع نفس اللاعب بنفس الـpid = استئناف بنفس النقط', () {
    test('النقط محفوظة والإجابات بتكمل بعد الرجوع', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 2, seconds: 20, mix: 'mcq'),
        );
        final e = c.debugEngine;
        guestAnswer(c, 'g1', 0, 0); // صح
        c.answer(0);
        guestAnswer(c, 'g2', 1, 0); // غلط
        c.hostReveal();
        final scoreBefore = e.players['g1']!.score;
        expect(scoreBefore, greaterThan(500));
        toNextQuestion(async, c);
        // ضيف١ فصل ورجع بنفس المعرّف (حضوره اتبدّل بس)
        c.debugRoster([hostP, g2P]);
        c.debugRoster([hostP, g1P, g2P]);
        expect(e.players['g1']!.score, scoreBefore);
        expect(e.spectators, isEmpty); // راجع لاعب مش متفرج
        guestAnswer(c, 'g1', 0, 1);
        expect(e.answers['g1']?.choice, 0);
        c.answer(0);
        guestAnswer(c, 'g2', 0, 1);
        c.hostReveal();
        expect(e.players['g1']!.score, greaterThan(scoreBefore));
        c.dispose();
      });
    });
  });

  group('S7: جيم كامل مختلط — مجموع الجولات = نتيجة المنصة', () {
    test('المنصة بتجمع مكاسب كل الجولات لكل لاعب', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 5, seconds: 20, mix: 'mixed'),
        );
        final gains = <String, int>{};
        void collectGains() {
          final results = (c.gameState!['results'] as List)
              .cast<Map<String, dynamic>>();
          for (final r in results) {
            gains[r['id'] as String] =
                (gains[r['id'] as String] ?? 0) + (r['gain'] as int);
          }
        }

        // ج١ MCQ (الصح ٠): مضيف و ضيف١ صح، ضيف٢ غلط
        c.answer(0);
        guestAnswer(c, 'g1', 0, 0);
        guestAnswer(c, 'g2', 1, 0);
        c.hostReveal();
        collectGains();
        toNextQuestion(async, c);
        // ج٢ MCQ (الصح ٠): ضيف١ و ضيف٢ صح، المضيف غلط
        c.answer(1);
        guestAnswer(c, 'g1', 0, 1);
        guestAnswer(c, 'g2', 0, 1);
        c.hostReveal();
        collectGains();
        toNextQuestion(async, c);
        // ج٣ معضلة: ٠، ٠، ١ — العدّ [2,1] والأغلبية +200
        expect(c.gameState?['roundType'], 'dilemma');
        c.answer(0);
        guestAnswer(c, 'g1', 0, 2);
        guestAnswer(c, 'g2', 1, 2);
        c.hostReveal();
        final counts3 = (c.gameState!['counts'] as List).cast<int>();
        expect(counts3, [2, 1]);
        collectGains();
        toNextQuestion(async, c);
        // ج٤ MCQ (الصح ٠): مضيف و ضيف٢ صح، ضيف١ غلط
        c.answer(0);
        guestAnswer(c, 'g1', 1, 3);
        guestAnswer(c, 'g2', 0, 3);
        c.hostReveal();
        collectGains();
        toNextQuestion(async, c);
        // ج٥ معضلة: ٠، ٠، ١ — العدّ [2,1] والأغلبية +200
        expect(c.gameState?['roundType'], 'dilemma');
        c.answer(0);
        guestAnswer(c, 'g1', 0, 4);
        guestAnswer(c, 'g2', 1, 4);
        c.hostReveal();
        final counts = (c.gameState!['counts'] as List).cast<int>();
        expect(counts, [2, 1]);
        collectGains();
        // للمنصة
        c.hostShowBoard();
        expect(c.gameState?['isLast'], isTrue);
        c.hostNext();
        expect(c.gameState?['phase'], 'podium');
        final standings = (c.gameState!['standings'] as List)
            .cast<Map<String, dynamic>>();
        expect(standings.length, 3);
        for (final s in standings) {
          expect(s['score'], gains[s['id']], reason: 'لاعب ${s['id']}');
        }
        expect(
          standings.every(
            (s) =>
                standings.indexOf(s) == 0 ||
                (standings[standings.indexOf(s) - 1]['score'] as int) >=
                    (s['score'] as int),
          ),
          isTrue,
        );
        c.dispose();
      });
    });
  });

  group('S8: إجابة مكررة من نفس اللاعب — الأولى هي اللي تثبت', () {
    test('MCQ وتصويت: أول اختيار بيثبت والتكرار بيترفض', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P],
          settings: const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        guestAnswer(c, 'g1', 0, 0);
        guestAnswer(c, 'g1', 3, 0);
        expect(c.debugEngine.answers['g1']?.choice, 0);
        c.dispose();

        final v = hostAtQuestion(
          async,
          roster: [hostP, g1P],
          settings: const GameSettings(count: 1, mix: 'mixed'),
          rounds: [RoundDef.forVote(makeBanks().mostLikely[0])],
          seed: 7,
        );
        guestAnswer(v, 'g1', 'host', 0);
        guestAnswer(v, 'g1', 'g1', 0);
        expect(v.debugEngine.answers['g1']?.choice, 'host');
        v.dispose();
      });
    });
  });

  group('S9: «الكل جاوب» على اللاعبين المتصلين بس', () {
    test('لاعب فصل في نص السؤال ما يعلّقش الكشف', () {
      fakeAsync((async) {
        final c = hostAtQuestion(
          async,
          roster: [hostP, g1P, g2P],
          settings: const GameSettings(count: 1, seconds: 20, mix: 'mcq'),
        );
        // ضيف٢ فصل في نص السؤال من غير ما يجاوب
        c.debugRoster([hostP, g1P]);
        c.answer(0);
        guestAnswer(c, 'g1', 0, 0);
        expect(c.metaTotal, 2); // العدّاد على المتصلين بس
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        expect(c.debugEngine.players['g1']!.score, greaterThan(500));
        c.dispose();
      });
    });
  });

  group('نظافة الضيف', () {
    test('إعادة بث نفس السؤال ما تفكّش الاختيار، والكشف بيصفّر المعلّقة', () {
      fakeAsync((async) {
        final g = GameController(rng: Random(5));
        g.me = g1P;
        final nowMs = clock.now().millisecondsSinceEpoch;
        Map<String, dynamic> question(int idx) => {
          'phase': 'question',
          'index': idx,
          'durationMs': 20000,
          'deadline': nowMs + 60000,
          'playerCount': 3,
        };
        g.debugState(question(2));
        g.answer(1);
        expect(g.myChoice, 1);
        expect(g.answerPending, isTrue);
        // إعادة بث نفس السؤال (المضيف بعت الحالة تاني لحد دخل):
        // الاختيار المقفول يفضل زي ما هو
        g.debugState(question(2));
        expect(g.myChoice, 1);
        expect(g.answerPending, isTrue);
        // الكشف وصل: أي إجابة معلّقة خلاص انتهت
        g.debugState({'phase': 'reveal', 'index': 2, 'results': const []});
        expect(g.answerPending, isFalse);
        // سؤال جديد: بنبدأ نضاف
        g.debugState(question(3));
        expect(g.myChoice, isNull);
        g.dispose();
      });
    });
  });

  group('S10: الوضع التجريبي (بوتات) لسه شغال بالكامل', () {
    test('الديمو بيكمل لحد الكشف من غير متفرجين', () {
      fakeAsync((async) {
        final c = GameController(rng: Random(31));
        c.banks = makeBanks();
        c.startDemo();
        c.startGame(
          const GameSettings(count: 4, seconds: 2, mix: 'mixed'),
        );
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 2400));
        expect(c.gameState?['phase'], 'question');
        expect(c.gameState?['index'], 0);
        c.answer(0); // الصح في بنك الاختبار
        async.elapse(const Duration(seconds: 3));
        expect(c.canHostReveal, isTrue);
        c.hostReveal();
        final results = c.gameState!['results'] as List;
        expect(results.length, 6); // أنا + ٥ بوتات
        expect(c.debugEngine.spectators, isEmpty);
        expect(c.lastHostState?['spectators'], isEmpty);
        c.dispose();
      });
    });
  });
}
