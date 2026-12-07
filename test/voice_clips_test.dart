// ============================================================
// لمّة — اختبارات مقاطع صوت المضيف المسجّلة:
// خريطة الأجزاء 1..118 وروابطها، تشغيل الأجزاء بالترتيب مع
// فاصل الاسم، والرجوع لنطق الجهاز لو المقطع فشل قبل ما يبدأ —
// بنفس معنى نسخة الويب. المشغّلات هنا وهمية بالكامل.
// ============================================================
import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/clip_manifest.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/data/lines.dart';
import 'package:lamma/game/controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'voice_lines_test.dart' show FakeTtsEngine;

class FakeClipPlayer implements ClipAudioPlayer {
  final List<String> playedUrls = [];
  final List<double> playbackRates = [];
  final Set<String> failingUrls = {};
  bool failAll = false;
  int stopCalls = 0;

  final StreamController<void> _complete = StreamController<void>.broadcast();

  @override
  Stream<void> get onComplete => _complete.stream;

  @override
  Future<void> setPlaybackRate(double rate) async {
    playbackRates.add(rate);
  }

  @override
  Future<void> playUrl(String url) async {
    playedUrls.add(url);
    if (failAll || failingUrls.contains(url)) {
      throw Exception('clip failed');
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  void completeCurrent() => _complete.add(null);
}

Future<void> tick([int ms = 0]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('خريطة المقاطع', () {
    test('بتغطي 1..118 كلهم وكل جملة ليها أجزاء سليمة', () {
      expect(kClipParts.length, 118);
      for (var n = 1; n <= 118; n++) {
        final parts = kClipParts[n];
        expect(parts, isNotNull, reason: 'جملة $n ناقصة');
        expect(parts, isNotEmpty, reason: 'جملة $n فاضية');
        for (final part in parts!) {
          expect(part, isIn(['full', 'a', 'b']));
        }
        if (parts.contains('full')) {
          expect(parts, ['full'], reason: 'full لازم تكون لوحدها ($n)');
        }
      }
    });

    test('أجزاء عيّنات من كل البنوك زي سكربت التسجيل', () {
      expect(clipPartsFor(1), ['full']);
      expect(clipPartsFor(2), ['a']);
      expect(clipPartsFor(3), ['a', 'b']);
      expect(clipPartsFor(9), ['b']);
      expect(clipPartsFor(41), ['a', 'b']);
      expect(clipPartsFor(81), ['a', 'b']);
      expect(clipPartsFor(97), ['a', 'b']);
      expect(clipPartsFor(118), ['a', 'b']);
      expect(clipPartsFor(0), isNull);
      expect(clipPartsFor(119), isNull);
    });

    test('الروابط بتتظبط لثلاث خانات وبالترتيب', () {
      expect(clipUrlFor(3, 'a'), '${kClipBaseUrl}003_a.mp3?v=2');
      expect(clipUrlFor(7, 'full'), '${kClipBaseUrl}007_full.mp3?v=2');
      expect(clipUrlFor(118, 'b'), '${kClipBaseUrl}118_b.mp3?v=2');
      expect(clipUrlsFor(3), [
        '${kClipBaseUrl}003_a.mp3?v=2',
        '${kClipBaseUrl}003_b.mp3?v=2',
      ]);
      expect(clipUrlsFor(999), isEmpty);
    });
  });

  group('تشغيل المقاطع من خدمة النطق', () {
    Future<(VoiceLines, FakeTtsEngine, FakeClipPlayer)> ready() async {
      final tts = FakeTtsEngine({'ar-EG'});
      final clips = FakeClipPlayer();
      final service = VoiceLines(engine: tts, clipPlayer: clips);
      await service.init();
      return (service, tts, clips);
    }

    test('الأجزاء بتتشغّل بالترتيب وبينها فاصل، من غير TTS', () async {
      final (service, tts, clips) = await ready();
      final future = service.speakLine('جملة تجريبية', lineNo: 3);
      await tick();
      expect(clips.playedUrls, ['${kClipBaseUrl}003_a.mp3?v=2']);

      clips.completeCurrent();
      await tick(250); // فاصل الاسم 70ms وبعده الجزء التاني
      expect(clips.playedUrls, [
        '${kClipBaseUrl}003_a.mp3?v=2',
        '${kClipBaseUrl}003_b.mp3?v=2',
      ]);
      await future;
      expect(tts.spoken, isEmpty);
      // السرعة 1.5 بتتظبط قبل كل جزء.
      expect(clips.playbackRates, [1.5, 1.5]);
    });

    test('جملة بجزء واحد بتتشغّل مرة واحدة', () async {
      final (service, tts, clips) = await ready();
      await service.speakLine('جملة تجريبية', lineNo: 1);
      expect(clips.playedUrls, ['${kClipBaseUrl}001_full.mp3?v=2']);
      expect(tts.spoken, isEmpty);
    });

    test('فشل أول جزء قبل ما يبدأ بيرجع لنطق الجهاز', () async {
      final (service, tts, clips) = await ready();
      clips.failAll = true;
      await service.speakLine('عاش يا وحش 🎉', lineNo: 3);
      expect(clips.playedUrls, ['${kClipBaseUrl}003_a.mp3?v=2']);
      expect(tts.spoken, ['عاش يا وحش']);
    });

    test('فشل المقطع وفحص العربي بيقول مش متاح: النطق بيتحاول برضه', () async {
      // دي سلسلة العطل اللي حصلت فعليًا في نسخة الـrelease:
      // المقطع فشل قبل ما يبدأ (التحميل وقع) وفحص توفر العربي
      // قال «مش متاح» — قبل الإصلاح النتيجة كانت سكوت تام،
      // دلوقتي الـfallback بيظبط ar-EG وبيحاول ينطق فعليًا.
      final tts = FakeTtsEngine({'en-US'});
      final clips = FakeClipPlayer()..failAll = true;
      final service = VoiceLines(engine: tts, clipPlayer: clips);
      await service.init();

      await service.speakLine('عاش يا وحش 🎉', lineNo: 3);

      expect(clips.playedUrls, ['${kClipBaseUrl}003_a.mp3?v=2']);
      expect(tts.languageCalls, ['ar-EG']);
      expect(tts.spoken, ['عاش يا وحش']);
    });

    test('فشل جزء لاحق بعد البداية مفيهوش رجوع للنطق', () async {
      final (service, tts, clips) = await ready();
      clips.failingUrls.add('${kClipBaseUrl}003_b.mp3?v=2');
      final future = service.speakLine('جملة تجريبية', lineNo: 3);
      await tick();
      clips.completeCurrent();
      await future;
      expect(clips.playedUrls, [
        '${kClipBaseUrl}003_a.mp3?v=2',
        '${kClipBaseUrl}003_b.mp3?v=2',
      ]);
      expect(tts.spoken, isEmpty);
    });

    test('من غير رقم أو برقم مش معروف بيتنطق TTS بس', () async {
      final (service, tts, clips) = await ready();
      await service.speakLine('من غير رقم');
      await service.speakLine('برقم غريب', lineNo: 999);
      expect(clips.playedUrls, isEmpty);
      expect(tts.spoken, ['من غير رقم', 'برقم غريب']);
    });

    test('الكتم بيقفل المقاطع زي النطق بالظبط', () async {
      final (service, tts, clips) = await ready();
      await service.setEnabled(false);
      await service.speakLine('مش هتتقال', lineNo: 3);
      expect(clips.playedUrls, isEmpty);
      expect(tts.spoken, isEmpty);
    });

    test('الإيقاف في نص المقطع بيوقفه ومفيش جزء تاني بيبدأ', () async {
      final (service, tts, clips) = await ready();
      final future = service.speakLine('جملة تجريبية', lineNo: 3);
      await tick();
      expect(clips.playedUrls, ['${kClipBaseUrl}003_a.mp3?v=2']);

      await service.stop();
      expect(clips.stopCalls, 1);
      clips.completeCurrent();
      await tick(250);
      await future;
      expect(clips.playedUrls, ['${kClipBaseUrl}003_a.mp3?v=2']);
      expect(tts.spoken, isEmpty);
    });
  });

  group('تسخين المقاطع عند دخول الغرفة', () {
    test('بيطلب كل روابط الخريطة مرة واحدة بس وبنفس ترتيبها', () {
      fakeAsync((async) {
        final fetched = <String>[];
        Future<void> fakeFetch(Uri url) async {
          fetched.add(url.toString());
        }

        unawaited(warmVoiceClips(fetch: fakeFetch));
        async.elapse(const Duration(seconds: 30));

        final total = kClipParts.values.fold<int>(
          0,
          (sum, parts) => sum + parts.length,
        );
        expect(fetched.length, total);
        expect(fetched.first, clipUrlFor(1, 'full'));
        expect(fetched.last, clipUrlFor(118, 'b'));
        expect(fetched, contains(clipUrlFor(97, 'a')));

        // النداء التاني ما بيطلبش حاجة — التسخين مرة واحدة بس.
        unawaited(warmVoiceClips(fetch: fakeFetch));
        async.elapse(const Duration(seconds: 30));
        expect(fetched.length, total);
      });
    });
  });

  group('تتبع رقم الجملة في المتحكم', () {
    test('الاختيار بيسجّل الرقم العام حسب بداية البنك', () {
      final c = GameController(rng: Random(7));

      final praise = c.pickLine(kPraiseLines, 'p1', 1);
      final praiseNo = c.lastLineNoFor('p1');
      expect(praiseNo, inInclusiveRange(1, 40));
      expect(kPraiseLines[praiseNo! - 1], praise);

      final roast = c.pickLine(kRoastLines, 'p1', 41);
      final roastNo = c.lastLineNoFor('p1');
      expect(roastNo, inInclusiveRange(41, 80));
      expect(kRoastLines[roastNo! - 41], roast);

      final crown = c.pickLine(kVoteCrownLines, 'p1', 97);
      final crownNo = c.lastLineNoFor('p1');
      expect(crownNo, inInclusiveRange(97, 102));
      expect(kVoteCrownLines[crownNo! - 97], crown);
    });

    test('من غير offset مفيش رقم بيتسجّل', () {
      final c = GameController(rng: Random(3));
      c.pickLine(kVoteWinLines, 'p2');
      expect(c.lastLineNoFor('p2'), isNull);
      expect(c.lastLineNoFor('حد تاني'), isNull);
    });
  });
}
