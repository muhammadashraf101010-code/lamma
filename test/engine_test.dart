// ============================================================
// لمّة — اختبارات محرك اللعبة: النقط والألقاب وبناء الجولات
// القيم المتوقعة منقولة من سلوك نسخة الويب (main.js) بالحرف.
// ============================================================
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/data/banks.dart';
import 'package:lamma/game/engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlayerInfo player(String id, String name) =>
    PlayerInfo(id: id, name: name, emoji: '🦁', color: '#d9a521');

GameEngine engineWith(List<PlayerInfo> ps) {
  final e = GameEngine();
  e.syncPlayers(ps);
  return e;
}

const q1 = McqQuestion(
  id: 'q1',
  category: 'معلومات عامة',
  q: 'سؤال؟',
  choices: ['أ', 'ب', 'ج', 'د'],
  answer: 2,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('نقط سؤال MCQ حسب السرعة', () {
    test('أسرع إجابة = 1000 وأبطأ إجابة = 500', () {
      expect(GameEngine.mcqGain(0, 20000), 1000);
      expect(GameEngine.mcqGain(20000, 20000), 500);
      expect(GameEngine.mcqGain(10000, 20000), 750);
      expect(GameEngine.mcqGain(5000, 20000), 875);
    });

    test('الوقت بره المدى بيتلجم لحدود المدى', () {
      expect(GameEngine.mcqGain(99999, 20000), 500);
      expect(GameEngine.mcqGain(-50, 20000), 1000);
    });
  });

  group('قفل سؤال MCQ', () {
    test('صح وغلط واللي ما جاوبش: نقط وستريك وعدّادات', () {
      final e = engineWith([
        player('p1', 'أحمد'),
        player('p2', 'منى'),
        player('p3', 'كريم'),
      ]);
      final round = RoundDef.forMcq(q1, 20);
      e.startRound(e.players.values.map((p) => p.info).toList());
      e.collectAnswer('p1', 2, 2000, 20000); // صح وسريع
      e.collectAnswer('p2', 1, 3000, 20000); // غلط
      // p3 ما جاوبش
      final r = e.closeMcq(round, 20000);
      final results = (r['results'] as List).cast<Map<String, dynamic>>();
      final byId = {for (final x in results) x['id'] as String: x};

      expect(byId['p1']!['correct'], isTrue);
      expect(byId['p1']!['gain'], 950); // 500 + 500*(1-0.1)
      expect(byId['p1']!['streak'], 1);
      expect(byId['p2']!['correct'], isFalse);
      expect(byId['p2']!['gain'], 0);
      expect(byId['p3']!['choice'], -1);
      expect(byId['p3']!['gain'], 0);
      expect(r['counts'], [0, 1, 1, 0]);
      final fastest = r['fastest'] as Map<String, dynamic>;
      expect(fastest['id'], 'p1');
      expect(e.players['p1']!.correctCount, 1);
      expect(e.players['p1']!.correctTimeSum, 2000);
      expect(e.players['p2']!.answered, 1);
      expect(e.players['p3']!.answered, 0);
    });

    test('الستريك بيتصفّر مع الغلط وبيتراكم مع الصح', () {
      final e = engineWith([player('p1', 'أحمد')]);
      final round = RoundDef.forMcq(q1, 20);
      e.startRound(const []);
      e.collectAnswer('p1', 2, 1000, 20000);
      e.closeMcq(round, 20000);
      e.startRound(const []);
      e.collectAnswer('p1', 2, 1000, 20000);
      e.closeMcq(round, 20000);
      expect(e.players['p1']!.streak, 2);
      expect(e.players['p1']!.bestStreak, 2);
      e.startRound(const []);
      e.collectAnswer('p1', 0, 1000, 20000);
      e.closeMcq(round, 20000);
      expect(e.players['p1']!.streak, 0);
      expect(e.players['p1']!.bestStreak, 2);
    });

    test('إجابة مكررة من نفس اللاعب بتترفض', () {
      final e = engineWith([player('p1', 'أحمد')]);
      e.startRound(const []);
      expect(e.collectAnswer('p1', 2, 1000, 20000), isTrue);
      expect(e.collectAnswer('p1', 1, 1000, 20000), isFalse);
      expect(e.answers.length, 1);
    });
  });

  group('قفل جولة التصويت', () {
    test('اللي مع الأغلبية +300 والمتوّج بياخد الأصوات', () {
      final ps = [
        player('p1', 'أحمد'),
        player('p2', 'منى'),
        player('p3', 'كريم'),
        player('p4', 'سلمى'),
      ];
      final e = engineWith(ps);
      e.startRound(ps);
      e.collectAnswer('p1', 'p2', 1000, 15000);
      e.collectAnswer('p2', 'p2', 1000, 15000);
      e.collectAnswer('p3', 'p2', 1000, 15000);
      e.collectAnswer('p4', 'p1', 1000, 15000);
      final r = e.closeVote();
      expect(r['winnerIds'], ['p2']);
      final results = (r['results'] as List).cast<Map<String, dynamic>>();
      final byId = {for (final x in results) x['id'] as String: x};
      expect(byId['p1']!['gain'], 300);
      expect(byId['p2']!['gain'], 300);
      expect(byId['p3']!['gain'], 300);
      expect(byId['p4']!['gain'], 0);
      expect(byId['p4']!['withMajority'], isFalse);
      expect(e.players['p2']!.votesReceived, 3);
      expect(e.players['p1']!.votesReceived, 1);
      expect(e.players['p1']!.majorityHits, 1);
      final tally = (r['tally'] as List).cast<Map<String, dynamic>>();
      expect(tally.first['id'], 'p2');
      expect(tally.first['votes'], 3);
      expect(tally.first['pct'], 75);
    });
  });

  group('قفل جولة المعضلة', () {
    test('جهة الأغلبية +200 والنسب بتتحسب', () {
      final e = engineWith([
        player('p1', 'أحمد'),
        player('p2', 'منى'),
        player('p3', 'كريم'),
        player('p4', 'سلمى'),
      ]);
      e.startRound(const []);
      e.collectAnswer('p1', 0, 1000, 12000);
      e.collectAnswer('p2', 0, 1000, 12000);
      e.collectAnswer('p3', 1, 1000, 12000);
      final r = e.closeDilemma();
      expect(r['counts'], [2, 1]);
      expect(r['majority'], 0);
      expect(r['pctA'], 67);
      expect(r['pctB'], 33);
      final results = (r['results'] as List).cast<Map<String, dynamic>>();
      final byId = {for (final x in results) x['id'] as String: x};
      expect(byId['p1']!['gain'], 200);
      expect(byId['p2']!['gain'], 200);
      expect(byId['p3']!['gain'], 0);
      expect(byId['p4']!['gain'], 0);
      expect(e.players['p1']!.majorityHits, 1);
    });

    test('التعادل بيكافئ كل اللي جاوبوا ومن غير majorityHits', () {
      final e = engineWith([player('p1', 'أحمد'), player('p2', 'منى')]);
      e.startRound(const []);
      e.collectAnswer('p1', 0, 1000, 12000);
      e.collectAnswer('p2', 1, 1000, 12000);
      final r = e.closeDilemma();
      expect(r['majority'], -1);
      final results = (r['results'] as List).cast<Map<String, dynamic>>();
      expect(results.every((x) => x['gain'] == 200), isTrue);
      expect(e.players['p1']!.majorityHits, 0);
      expect(e.players['p2']!.majorityHits, 0);
    });
  });

  group('الترتيب وحركة المراكز', () {
    test('move بيتحسب من مراكز الجولة اللي فاتت', () {
      final e = engineWith([player('p1', 'أحمد'), player('p2', 'منى')]);
      e.players['p1']!.score = 100;
      e.players['p2']!.score = 200;
      var st = e.standingsWire();
      expect(st[0]['id'], 'p2');
      expect(st[0]['move'], 0);
      e.commitRanks(st);
      e.players['p1']!.score = 500;
      st = e.standingsWire();
      expect(st[0]['id'], 'p1');
      expect(st[0]['move'], 1); // طلع من 2 لـ 1
      expect(st[1]['move'], -1); // نزل من 1 لـ 2
    });
  });

  group('ألقاب نهاية اللعبة', () {
    test('كل الألقاب بتطلع لأصحابها بالنصوص الأصلية', () {
      final e = engineWith([player('p1', 'أحمد'), player('p2', 'منى')]);
      final p1 = e.players['p1']!;
      p1.correctTimeSum = 2000;
      p1.correctTimeCount = 2; // متوسط 1.0 ثانية
      p1.bestStreak = 3;
      p1.correctCount = 5;
      p1.answered = 10;
      p1.votesReceived = 4;
      p1.majorityHits = 2;
      p1.score = 3000;
      final p2 = e.players['p2']!;
      p2.correctTimeSum = 6000;
      p2.correctTimeCount = 2;
      p2.bestStreak = 1;
      p2.correctCount = 3;
      p2.answered = 10;
      p2.votesReceived = 1;
      p2.majorityHits = 3;
      p2.score = 2000;

      final awards = e.computeAwards(10);
      final byTitle = {for (final a in awards) a['title'] as String: a};

      expect(
        byTitle.keys,
        containsAll([
          'أسرع صباع',
          'شيخ الحارة',
          'ملك القعدة',
          'بتاع الكل',
          'أكتر واحد محبوب',
          'ملك التخمين',
        ]),
      );
      expect(byTitle['أسرع صباع']!['who'], 'أحمد');
      expect(
        byTitle['أسرع صباع']!['detail'],
        'بيجاوب صح في 1.0 ثانية… قبل ما السؤال يخلص يتقال',
      );
      expect(byTitle['شيخ الحارة']!['who'], 'أحمد');
      expect(
        byTitle['شيخ الحارة']!['detail'],
        '3 إجابات صح ورا بعض… عارف كل حاجة وزيادة',
      );
      expect(byTitle['ملك القعدة']!['who'], 'أحمد');
      expect(byTitle['أكتر واحد محبوب']!['who'], 'أحمد');
      expect(byTitle['ملك التخمين']!['who'], 'منى');
    });

    test('من غير جولات تصويت: «أكتر واحد محبوب» بيغيب وباقي الألقاب شغالة', () {
      final e = engineWith([player('p1', 'أحمد'), player('p2', 'منى')]);
      final p1 = e.players['p1']!;
      p1.correctTimeSum = 2000;
      p1.correctTimeCount = 2;
      p1.bestStreak = 3;
      p1.correctCount = 5;
      p1.answered = 10;
      p1.majorityHits = 2; // من أغلبية المعضلات بس — مفيش تصويت خالص
      p1.score = 3000;
      final p2 = e.players['p2']!;
      p2.correctCount = 3;
      p2.answered = 10;
      p2.score = 2000;
      // votesReceived = 0 عند الكل (الوضع الطبيعي بعد إلغاء التصويت)

      final awards = e.computeAwards(10);
      final byTitle = {for (final a in awards) a['title'] as String: a};
      expect(byTitle.keys, isNot(contains('أكتر واحد محبوب')));
      expect(
        byTitle.keys,
        containsAll([
          'أسرع صباع',
          'شيخ الحارة',
          'ملك القعدة',
          'بتاع الكل',
          'ملك التخمين',
        ]),
      );
      expect(byTitle['ملك التخمين']!['who'], 'أحمد');
      expect(awards.every((a) => (a['who'] as String).isNotEmpty), isTrue);
    });

    test('من غير إنجازات مفيش ألقاب', () {
      final e = engineWith([player('p1', 'أحمد'), player('p2', 'منى')]);
      expect(e.computeAwards(10), isEmpty);
    });

    test('ستريك 1 بس مش بياخد شيخ الحارة', () {
      final e = engineWith([player('p1', 'أحمد')]);
      e.players['p1']!.bestStreak = 1;
      final titles = e.computeAwards(10).map((a) => a['title']);
      expect(titles, isNot(contains('شيخ الحارة')));
    });
  });

  group('بناء الجولات', () {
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

    test('المختلط بيمشي على النمط: سؤال، سؤال، معضلة، سؤال، معضلة', () async {
      final rounds = await buildRounds(
        makeBanks(),
        const GameSettings(count: 10, seconds: 20, mix: 'mixed'),
        Random(42),
      );
      expect(rounds.length, 10);
      expect(rounds.map((r) => r.type).toList(), [
        'mcq',
        'mcq',
        'dilemma',
        'mcq',
        'dilemma',
        'mcq',
        'mcq',
        'dilemma',
        'mcq',
        'dilemma',
      ]);
      expect(rounds[2].durationMs, 12000); // معضلة
      expect(rounds[4].durationMs, 12000); // معضلة
      expect(rounds[0].durationMs, 20000); // MCQ بوقت الإعدادات
    });

    test('أسئلة بس واختيار بس، وقيمة «تصويت» القديمة بتتعامل كمختلط', () async {
      final mcqOnly = await buildRounds(
        makeBanks(),
        const GameSettings(count: 5, mix: 'mcq'),
        Random(1),
      );
      expect(mcqOnly.every((r) => r.type == 'mcq'), isTrue);
      expect(mcqOnly.length, 5);
      final dilemmaOnly = await buildRounds(
        makeBanks(),
        const GameSettings(count: 5, mix: 'dilemma'),
        Random(1),
      );
      expect(dilemmaOnly.every((r) => r.type == 'dilemma'), isTrue);
      expect(dilemmaOnly.length, 5);
      // قيمة 'vote' من نسخة قديمة: مفيش أي جولة تصويت، والنمط مختلط
      final legacyVote = await buildRounds(
        makeBanks(),
        const GameSettings(count: 5, mix: 'vote'),
        Random(1),
      );
      expect(legacyVote.length, 5);
      expect(legacyVote.any((r) => r.type == 'vote'), isFalse);
      expect(legacyVote.map((r) => r.type).toList(), [
        'mcq',
        'mcq',
        'dilemma',
        'mcq',
        'dilemma',
      ]);
    });

    test('مسح بذور: صفر جولات تصويت في كل أوضاع الخلط', () async {
      // بنوك كبيرة كفاية إن أي وضع يملأ ٢٠ جولة من نوعه
      final bigBanks = QuestionBanks(
        mcq: [
          for (var i = 0; i < 40; i++)
            McqQuestion(
              id: 'q$i',
              category: 'معلومات عامة',
              q: 'سؤال $i',
              choices: const ['أ', 'ب', 'ج', 'د'],
              answer: 0,
            ),
        ],
        mostLikely: [
          for (var i = 0; i < 40; i++)
            MostLikelyPrompt(id: 'ml$i', prompt: 'مين أكتر حد $i'),
        ],
        dilemmas: [
          for (var i = 0; i < 40; i++)
            Dilemma(id: 'dl$i', q: 'تختار إيه؟', a: 'أ $i', b: 'ب $i'),
        ],
      );
      for (final mix in ['mixed', 'mcq', 'dilemma', 'vote']) {
        for (var seed = 1; seed <= 40; seed++) {
          final rounds = await buildRounds(
            bigBanks,
            GameSettings(count: 20, mix: mix),
            Random(seed),
          );
          expect(
            rounds.any((r) => r.type == 'vote'),
            isFalse,
            reason: 'mix=$mix seed=$seed',
          );
          expect(rounds.length, 20, reason: 'mix=$mix seed=$seed');
        }
      }
    });
  });

  group('مستوى الأسئلة', () {
    // بنك متوازن: 12 سؤال من كل مستوى (1 سهل، 2 متوسط، 3 صعب)
    List<McqQuestion> tieredBank() => [
      for (var lvl = 1; lvl <= 3; lvl++)
        for (var i = 0; i < 12; i++)
          McqQuestion(
            id: 'L$lvl-$i',
            category: 'معلومات عامة',
            q: 'سؤال مستوى $lvl رقم $i',
            choices: const ['أ', 'ب', 'ج', 'د'],
            answer: 0,
            difficulty: lvl,
          ),
    ];

    QuestionBanks tieredBanks() => QuestionBanks(
      mcq: tieredBank(),
      mostLikely: [
        for (var i = 0; i < 10; i++)
          MostLikelyPrompt(id: 'ml$i', prompt: 'مين أكتر حد $i'),
      ],
      dilemmas: [
        for (var i = 0; i < 10; i++)
          Dilemma(id: 'dl$i', q: 'تختار إيه؟', a: 'أ $i', b: 'ب $i'),
      ],
    );

    test('سهل ومتوسط وصعب: كل اختيار بيجيب من مستواه بس', () async {
      final bank = tieredBank();
      final easy = await pickQuestions(
        bank,
        difficulty: 'easy',
        count: 6,
        rng: Random(3),
      );
      expect(easy.length, 6);
      expect(easy.every((q) => q.difficulty == 1), isTrue);
      final medium = await pickQuestions(
        bank,
        difficulty: 'medium',
        count: 6,
        rng: Random(3),
      );
      expect(medium.length, 6);
      expect(medium.every((q) => q.difficulty == 2), isTrue);
      final hard = await pickQuestions(
        bank,
        difficulty: 'hard',
        count: 6,
        rng: Random(3),
      );
      expect(hard.length, 6);
      expect(hard.every((q) => q.difficulty == 3), isTrue);
    });

    test('على ذوقك: خليط متنوع من كل المستويات من غير نمط تصاعدي', () async {
      final picked = await pickQuestions(
        tieredBank(),
        difficulty: 'taste',
        count: 12,
        rng: Random(5),
      );
      expect(picked.length, 12);
      final levels = picked.map((q) => q.difficulty).toSet();
      // أكتر من مستوى واحد حاضر في الخليط
      expect(levels.length, greaterThan(1));
      // ومش مترتب تصاعديًا زي التدرج
      final seq = picked.map((q) => q.difficulty).toList();
      final sorted = [...seq]..sort();
      expect(seq, isNot(equals(sorted)));
    });

    test('بالتدرج: سهل في الأول ومتوسط في النص وصعب في الآخر بالترتيب', () async {
      final nine = await pickQuestions(
        tieredBank(),
        difficulty: 'ramp',
        count: 9,
        rng: Random(7),
      );
      expect(nine.map((q) => q.difficulty).toList(), [1, 1, 1, 2, 2, 2, 3, 3, 3]);
      final ten = await pickQuestions(
        tieredBank(),
        difficulty: 'ramp',
        count: 10,
        rng: Random(7),
      );
      expect(
        ten.map((q) => q.difficulty).toList(),
        [1, 1, 1, 1, 2, 2, 2, 3, 3, 3],
      );
    });

    test('مستوى واحد وبنكه صغير: بنكمّل العدد من باقي المستويات', () async {
      final small = <McqQuestion>[
        for (var i = 0; i < 2; i++)
          McqQuestion(
            id: 'e$i',
            category: 'معلومات عامة',
            q: 'سهل $i',
            choices: const ['أ', 'ب', 'ج', 'د'],
            answer: 0,
            difficulty: 1,
          ),
        for (var i = 0; i < 10; i++)
          McqQuestion(
            id: 'm$i',
            category: 'معلومات عامة',
            q: 'متوسط $i',
            choices: const ['أ', 'ب', 'ج', 'د'],
            answer: 0,
            difficulty: 2,
          ),
      ];
      final picked = await pickQuestions(
        small,
        difficulty: 'easy',
        count: 5,
        rng: Random(2),
      );
      expect(picked.length, 5);
      // السهلين الاتنين داخلين، والباقي تكملة
      expect(picked.where((q) => q.difficulty == 1).length, 2);
    });

    test('بناء الجولات بيحترم المستوى: صعب بس، وتدرج في المختلط', () async {
      final hardOnly = await buildRounds(
        tieredBanks(),
        const GameSettings(count: 5, mix: 'mcq', difficulty: 'hard'),
        Random(4),
      );
      expect(hardOnly.length, 5);
      expect(
        hardOnly.every((r) => r.type == 'mcq' && r.mcq!.difficulty == 3),
        isTrue,
      );

      final mixed = await buildRounds(
        tieredBanks(),
        const GameSettings(count: 10, mix: 'mixed', difficulty: 'ramp'),
        Random(4),
      );
      expect(mixed.length, 10);
      // جولات الـMCQ الستة ماشية بالتدرج، وجولات الرأي زي ما هي
      final mcqLevels = [
        for (final r in mixed)
          if (r.type == 'mcq') r.mcq!.difficulty,
      ];
      expect(mcqLevels, [1, 1, 2, 2, 3, 3]);
      expect(mixed.where((r) => r.type == 'vote').length, 0);
      expect(mixed.where((r) => r.type == 'dilemma').length, 4);
    });
  });
}
