// ============================================================
// لمّة — نطق جمل اللاعب الشخصية (Text-to-Speech)
// الخدمة دي مسؤولة عن قراءة جملة اللاعب المحلي بس — التشجيع أو
// الغيظ الخفيف اللي بيظهر له هو بعد الكشف — على تليفونه هو.
// مفيش أي نطق لجمل لاعبين تانيين، وشاشة العرض ما بتنطقش أبدًا
// لأنها ببساطة ما بتستدعيش الخدمة دي.
// الأولوية لمقاطع صوت المضيف الحقيقية المسجّلة (حسب رقم الجملة
// العالمي 1..118) — ولو المقطع فشل قبل ما يبدأ، بنرجع لنطق
// الجهاز المحلي (TTS) بنفس النص، زي نسخة الويب بالظبط.
// ============================================================
import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clip_manifest.dart';

/// واجهة صغيرة عشان كود اللعبة والاختبارات يقدروا يستبدلوا
/// محرك النطق الحقيقي ببديل وهمي من غير أي قنوات منصة.
abstract interface class VoiceLineSpeaker {
  bool get enabled;

  Future<void> init();

  Future<void> setEnabled(bool value);

  /// بينطق الجملة: بمقاطع الصوت المسجّلة لو [lineNo] معروف وليه
  /// أجزاء، وإلا بنطق الجهاز المحلي.
  Future<void> speakLine(String text, {int? lineNo});

  Future<void> stop();
}

/// أضيق واجهة مطلوبة من مشغّل مقاطع الصوت المسجّلة — بتعزل
/// مكتبة audioplayers عن منطق التسلسل والـ fallback عشان يتختبر.
abstract interface class ClipAudioPlayer {
  /// بيبث حدث كل ما مقطع يخلص تشغيله الطبيعي (الإيقاف اليدوي
  /// ما بيبثّش — الإيقاف بيصحّي الانتظار من طريق تاني).
  Stream<void> get onComplete;

  /// بيبدأ تشغيل الرابط وبيكمل لما المشغّل يجهز ويبدأ فعليًا —
  /// أي فشل في التحميل أو التجهيز بيظهر هنا كاستثناء.
  Future<void> playUrl(String url);

  /// بيظبط سرعة التشغيل — بيتنده قبل كل جزء عشان السرعة تفضل
  /// مطبّقة على كل جزء، حتى بعد الإيقاف وإعادة استخدام المشغّل.
  Future<void> setPlaybackRate(double rate);

  Future<void> stop();
}

/// مشغّل الإنتاج: audioplayers بيتبنى بكسلان عند أول مقطع فعلي،
/// فمجرد إنشاء الخدمة ما بيفتحش أي قناة منصة.
class AudioplayersClipPlayer implements ClipAudioPlayer {
  AudioPlayer? _playerOrNull;

  AudioPlayer get _player => _playerOrNull ??= AudioPlayer();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> playUrl(String url) => _player.play(UrlSource(url));

  @override
  Future<void> setPlaybackRate(double rate) => _player.setPlaybackRate(rate);

  @override
  Future<void> stop() async {
    final player = _playerOrNull;
    if (player == null) return;
    await player.stop();
  }
}

/// أضيق واجهة مطلوبة من محرك TTS — بتسهّل الاختبار بعزل
/// اختلافات المنصات ومكتبة flutter_tts نفسها.
abstract interface class TextToSpeechEngine {
  Future<bool> isLanguageAvailable(String language);

  Future<void> setLanguage(String language);

  Future<void> setPitch(double pitch);

  Future<void> speak(String text);

  Future<void> stop();
}

/// محرك الإنتاج: flutter_tts بيتبنى بكسلان عند أول نطق فعلي،
/// فمجرد إنشاء الخدمة أو إيقافها قبل أي نطق ما بيفتحش قناة منصة.
class FlutterTextToSpeechEngine implements TextToSpeechEngine {
  FlutterTts? _ttsOrNull;

  FlutterTts get _tts => _ttsOrNull ??= FlutterTts();

  @override
  Future<bool> isLanguageAvailable(String language) async {
    final result = await _tts.isLanguageAvailable(language);
    return result == true || result == 1;
  }

  @override
  Future<void> setLanguage(String language) async {
    await _tts.setLanguage(language);
  }

  @override
  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch);
  }

  @override
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    final tts = _ttsOrNull;
    if (tts == null) return;
    await tts.stop();
  }
}

/// بينضّف الجملة المعروضة قبل النطق: الإيموجي والرموز الزخرفية
/// بتتشال، والمسافات بتتظبط، والنص والاسم والأرقام بيضلوا زي ما هم.
String cleanSpokenText(String text) {
  var cleaned = text.replaceAll(
    RegExp(
      r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}'
      r'\u{FE00}-\u{FE0F}\u{200D}]',
      unicode: true,
    ),
    ' ',
  );
  cleaned = cleaned.replaceAll(
    RegExp(r'[^\p{L}\p{M}\p{N}\s.,!?؟،؛:\-]', unicode: true),
    ' ',
  );
  return cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class VoiceLines implements VoiceLineSpeaker {
  VoiceLines({TextToSpeechEngine? engine, ClipAudioPlayer? clipPlayer})
    : _engine = engine ?? FlutterTextToSpeechEngine(),
      _clipPlayer = clipPlayer ?? AudioplayersClipPlayer();

  static const String preferenceKey = 'lamma_voice_lines_enabled';

  /// الفاصل بين أجزاء المقطع الواحد — مكان اسم اللاعب اللي
  /// بيضل ظاهر على الشاشة (نفس الـ 70ms بتاعة نسخة الويب).
  static const Duration clipPartGap = Duration(milliseconds: 70);

  /// سرعة تشغيل مقاطع المضيف — الإيقاع الطبيعي كان بطيء
  /// والمضيف طلب تسريعه (نفس الـ 1.5 بتاعة نسخة الويب).
  static const double clipPlaybackRate = 1.5;

  /// النسخة اللي بتستخدمها اللعبة. الاختبارات تقدر تستبدلها
  /// ببديل وهمي قبل بناء الواجهة.
  static VoiceLineSpeaker instance = VoiceLines();

  final TextToSpeechEngine _engine;
  final ClipAudioPlayer _clipPlayer;

  bool _enabled = true;
  bool _initialized = false;
  bool _configured = false;
  bool _engineStarted = false;

  // حالة تشغيل المقاطع: _clipToken بيتزوّد مع كل جلسة/إيقاف
  // عشان أي تسلسل قديم يصحى يلاقي نفسه ملغي، و_clipWake بيصحّي
  // انتظار نهاية الجزء لما الإيقاف ييجي من بره.
  int _clipToken = 0;
  bool _clipEngaged = false;
  Completer<void>? _clipWake;

  @override
  bool get enabled => _enabled;

  @override
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(preferenceKey) ?? true;
    } catch (_) {
      // النطق لمسة إضافية — لو التخزين مش متاح بنكمّل بالافتراضي.
      _enabled = true;
    }
  }

  @override
  Future<void> setEnabled(bool value) async {
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(preferenceKey, value);
    } catch (_) {}
    if (!value) await stop();
  }

  Future<bool> _languageAvailable(String language) async {
    try {
      return await _engine.isLanguageAvailable(language);
    } catch (_) {
      // فشل الفحص نفسه مش معناه إن اللغة مش موجودة — بنكمّل
      // بمحاولة النطق الفعلية بدل ما نسكت خالص.
      return false;
    }
  }

  Future<bool> _configure() async {
    if (_configured) return true;
    _engineStarted = true;
    try {
      if (await _languageAvailable('ar-EG')) {
        await _engine.setLanguage('ar-EG');
      } else if (await _languageAvailable('ar')) {
        await _engine.setLanguage('ar');
      } else {
        // فحص التوفر على أندرويد بيقلّ التقرير على أجهزة كتير
        // (بيقول «مش متاحة» والمحرك بينطقها عادي لما تتظبط)،
        // فبنظبط ar-EG وبنحاول النطق على أي حال — زي نسخة الويب
        // اللي بتظبط lang وبتنطق من غير بوابة توفر. لو المحرك
        // فعلًا ما عندوش عربي، النطق نفسه هيفشل وبيعدّي بصمت.
        await _engine.setLanguage('ar-EG');
      }
      await _engine.setPitch(1.05);
      _configured = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> speakLine(String text, {int? lineNo}) async {
    // ما بننطقش قبل التهيئة: ده بيخلي بناء الواجهات والاختبارات
    // من غير تهيئة مقصودة آمن تمامًا من أي استدعاء منصة.
    if (!_enabled || !_initialized) return;
    // أي مقطع شغال يقف قبل الجملة الجديدة — زي stopSpeaking في الويب.
    await _stopClips();
    if (lineNo != null) {
      final parts = clipPartsFor(lineNo);
      if (parts != null && parts.isNotEmpty) {
        if (await _playClipParts(lineNo, parts)) return;
        // المقطع وقع قبل ما يبدأ (شبكة/404/خطأ مشغّل) — ارجع للنطق المحلي.
      }
    }
    await _speakWithTts(text);
  }

  Future<void> _speakWithTts(String text) async {
    final cleaned = cleanSpokenText(text);
    if (cleaned.isEmpty) return;
    try {
      if (!await _configure()) return;
      await _engine.stop();
      await _engine.speak(cleaned);
    } catch (_) {
      _configured = false;
      // أي فشل في TTS بيعدّي بصمت — الجملة المكتوبة لسه ظاهرة.
    }
  }

  /// بيشغّل أجزاء جملة مسجّلة ورا بعض بنفس ترتيب الخريطة، بفاصل
  /// صغير بين كل جزء والتاني مكان الاسم. بيرجع true لو أول جزء
  /// بدأ فعليًا — وده شرط الـ fallback عند اللي بيستدعيه، زي
  /// علم started في نسخة الويب.
  Future<bool> _playClipParts(int lineNo, List<String> parts) async {
    final token = ++_clipToken;
    // أي نطق جهاز شغال يقف قبل المقاطع — الصوتين ما يركبوش بعض.
    if (_engineStarted) {
      try {
        await _engine.stop();
      } catch (_) {}
    }
    var started = false;
    for (var i = 0; i < parts.length; i++) {
      if (token != _clipToken) return started;
      _clipEngaged = true;
      try {
        await _clipPlayer.setPlaybackRate(clipPlaybackRate);
      } catch (_) {
        // السرعة لمسة تحسينية — لو فشلت بنكمّل بالسرعة العادية.
      }
      try {
        await _clipPlayer.playUrl(clipUrlFor(lineNo, parts[i]));
        started = true;
      } catch (_) {
        return started;
      }
      if (i == parts.length - 1) break;
      await _waitForPartEnd();
      if (token != _clipToken) return started;
      await Future<void>.delayed(clipPartGap);
    }
    return started;
  }

  /// بيستنى نهاية الجزء الحالي: حدث اكتمال المشغّل أو إشارة
  /// إيقاف من بره (نفس الـ completer بيصحّي الاتنين).
  Future<void> _waitForPartEnd() async {
    final wake = Completer<void>();
    _clipWake = wake;
    final sub = _clipPlayer.onComplete.listen((_) {
      if (!wake.isCompleted) wake.complete();
    });
    try {
      await wake.future;
    } catch (_) {
      // أخطاء ستريم المشغّل اختيارية — بنكمّل بصمت.
    } finally {
      await sub.cancel();
      if (identical(_clipWake, wake)) _clipWake = null;
    }
  }

  Future<void> _stopClips() async {
    _clipToken++;
    final wake = _clipWake;
    if (wake != null && !wake.isCompleted) wake.complete();
    if (!_clipEngaged) return;
    _clipEngaged = false;
    try {
      await _clipPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    await _stopClips();
    if (!_engineStarted) return;
    try {
      await _engine.stop();
    } catch (_) {}
  }
}

/// دالة جلب بسيطة لتسخين المقاطع — قابلة للاستبدال في الاختبارات.
typedef ClipWarmFetch = Future<void> Function(Uri url);

bool _clipsWarmed = false;

/// تسخين كاش المقاطع أول ما ندخل غرفة: تنزيل هادي في الخلفية
/// عشان الجملة تشتغل لحظيًا مع ظهور النتيجة بدل ما تستنى النت —
/// نفس warmVoiceClips في نسخة الويب. الدفعات هنا بتتوالى بانتظار
/// كل 6 روابط مع بعض (حدّ للتزامن) من غير فواصل زمنية: مؤقّتات
/// الويب المتباعدة ما ليهاش مقابل نضيف في Flutter وبتسيب مؤقّتات
/// معلّقة بعد إغلاق الشاشة. بتتنفذ مرة واحدة بس في عمر التطبيق،
/// وأي فشل بيعدّي بصمت.
Future<void> warmVoiceClips({ClipWarmFetch? fetch}) async {
  if (_clipsWarmed) return;
  _clipsWarmed = true;
  final urls = <Uri>[
    for (var n = 1; n <= kClipParts.length; n++)
      for (final url in clipUrlsFor(n)) Uri.parse(url),
  ];
  HttpClient? client;
  Future<void> httpFetch(Uri url) async {
    final c = client ??= HttpClient();
    final request = await c.getUrl(url);
    final response = await request.close();
    await response.drain<void>();
  }

  final doFetch = fetch ?? httpFetch;
  try {
    for (var i = 0; i < urls.length; i += 6) {
      final end = i + 6 > urls.length ? urls.length : i + 6;
      await Future.wait([
        for (var k = i; k < end; k++)
          doFetch(urls[k]).then((_) {}, onError: (_) {}),
      ]);
    }
  } catch (_) {
    // التسخين لمسة تحسينية — الجمل بتشتغل من غيره عادي.
  } finally {
    client?.close();
  }
}
