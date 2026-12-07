// ============================================================
// لمّة — اختبارات نطق الجمل الشخصية:
// تنضيف النص قبل النطق، أولوية ar-EG وبعدها أي عربي، بوابة
// مفتاح التشغيل المحفوظ، وإيقاف أي نطق جاري قبل الجديد.
// محرك TTS هنا وهمي بالكامل — مفيش أي قنوات منصة.
// ============================================================
import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/audio/voice_lines.dart';
import 'package:lamma/theme.dart';
import 'package:lamma/widgets/voice_toggle_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeTtsEngine implements TextToSpeechEngine {
  FakeTtsEngine(this.availableLanguages);

  final Set<String> availableLanguages;
  final List<String> languageCalls = [];
  final List<String> spoken = [];
  double? pitch;
  int stopCalls = 0;

  @override
  Future<bool> isLanguageAvailable(String language) async =>
      availableLanguages.contains(language);

  @override
  Future<void> setLanguage(String language) async {
    languageCalls.add(language);
  }

  @override
  Future<void> setPitch(double value) async {
    pitch = value;
  }

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

class FakeVoiceLineSpeaker implements VoiceLineSpeaker {
  bool _enabled = true;

  @override
  bool get enabled => _enabled;

  @override
  Future<void> init() async {}

  @override
  Future<void> setEnabled(bool value) async {
    _enabled = value;
  }

  @override
  Future<void> speakLine(String text, {int? lineNo}) async {}

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('تنضيف النص المنطوق', () {
    test('بيشيل الإيموجي والرموز وبيسيب الاسم والنقط', () {
      expect(
        cleanSpokenText(
          'دي سرعة البديهة اللي بنحبها يا محمد ⚡ 🎉 +889 نقطة 🔥',
        ),
        'دي سرعة البديهة اللي بنحبها يا محمد 889 نقطة',
      );
    });

    test('بيظبط المسافات وبيفرّغ النص اللي كله رموز', () {
      expect(cleanSpokenText('  عاش   يا   وحش  🔥 '), 'عاش يا وحش');
      expect(cleanSpokenText('🎉⚡🔥'), isEmpty);
    });
  });

  group('خدمة النطق', () {
    test('الافتراضي شغال وبيفضّل ar-EG وبيوقف قبل ما ينطق', () async {
      final engine = FakeTtsEngine({'ar-EG', 'ar'});
      final service = VoiceLines(engine: engine);
      await service.init();

      expect(service.enabled, isTrue);
      await service.speakLine('عاش يا محمد 🎉 +100 نقطة');

      expect(engine.languageCalls, ['ar-EG']);
      expect(engine.pitch, 1.05);
      expect(engine.stopCalls, 1);
      expect(engine.spoken, ['عاش يا محمد 100 نقطة']);
    });

    test('لو ar-EG مش متاحة بيقع على أي عربي (ar)', () async {
      final engine = FakeTtsEngine({'ar'});
      final service = VoiceLines(engine: engine);
      await service.init();

      await service.speakLine('عاش يا وحش 🔥');

      expect(engine.languageCalls, ['ar']);
      expect(engine.spoken, ['عاش يا وحش']);
    });

    test('فحص التوفر بيقول مفيش عربي: بنظبط ar-EG وبنحاول النطق برضه', () async {
      // فحص isLanguageAvailable على أندرويد بيقلّ التقرير على
      // أجهزة كتير — فالخدمة ما بتسكتش لمجرد إن الفحص قال لأ،
      // بتظبط ar-EG وبتحاول تنطق فعليًا زي نسخة الويب.
      final engine = FakeTtsEngine({'en-US'});
      final service = VoiceLines(engine: engine);
      await service.init();

      await service.speakLine('عاش يا وحش');

      expect(engine.languageCalls, ['ar-EG']);
      expect(engine.spoken, ['عاش يا وحش']);
    });

    test('المفتاح بيقفل النطق وبيتحفظ وبيوقف الجاري', () async {
      final engine = FakeTtsEngine({'ar-EG'});
      final service = VoiceLines(engine: engine);
      await service.init();
      await service.speakLine('الأولى');
      expect(engine.spoken, ['الأولى']);
      final stopsAfterFirst = engine.stopCalls;

      await service.setEnabled(false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(VoiceLines.preferenceKey), isFalse);
      expect(engine.stopCalls, stopsAfterFirst + 1);

      await service.speakLine('مش هتتنطق');
      expect(engine.spoken, ['الأولى']);

      await service.setEnabled(true);
      await service.speakLine('التانية 🎉');
      expect(engine.spoken, ['الأولى', 'التانية']);
      // كل نطق جديد بيوقف اللي قبله الأول
      expect(engine.stopCalls, stopsAfterFirst + 2);
    });

    test('التفضيل المحفوظ المقفول بيتحترم من أول تشغيل', () async {
      SharedPreferences.setMockInitialValues({VoiceLines.preferenceKey: false});
      final engine = FakeTtsEngine({'ar-EG'});
      final service = VoiceLines(engine: engine);
      await service.init();

      expect(service.enabled, isFalse);
      await service.speakLine('مش هتتنطق');
      expect(engine.spoken, isEmpty);
    });
  });

  testWidgets('زر النطق بيبدّل الأيقونة والحالة', (tester) async {
    final speaker = FakeVoiceLineSpeaker();
    const c = LammaColors.calm;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [c]),
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: 6,
                left: 12,
                child: VoiceLinesToggleButton(service: speaker),
              ),
            ],
          ),
        ),
      ),
    );

    final toggle = find.byKey(const ValueKey('voice-lines-toggle'));
    expect(toggle, findsOneWidget);
    expect(tester.getTopLeft(toggle), const Offset(12, 6));
    expect(find.text('🔊'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pump();
    expect(speaker.enabled, isFalse);
    expect(find.text('🔇'), findsOneWidget);
  });
}
