// ============================================================
// لمّة — اختبارات الروم الصوتي (LiveKit): اشتقاق اسم الغرفة،
// بوابة الإعدادات، وسلوك الخدمة ببدائل وهمية (من غير شبكة
// ولا قنوات منصة) + بوابات المتحكم (ديمو/مش متفعل).
// ============================================================
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lamma/game/controller.dart';
import 'package:lamma/game/engine.dart';
import 'package:lamma/net/voice_room.dart';

class FakeFetcher implements VoiceTokenFetcher {
  int calls = 0;
  String? lastRoom;
  String? lastIdentity;
  bool fail = false;

  @override
  Future<VoiceToken> fetchToken({
    required String room,
    required String identity,
    required String name,
  }) async {
    calls++;
    lastRoom = room;
    lastIdentity = identity;
    if (fail) throw Exception('بوابة التوكن واقعة');
    return const VoiceToken(token: 'tok', url: 'wss://fake.livekit.cloud');
  }
}

class FakeConnection implements VoiceConnection {
  final StreamController<Set<String>> _ctrl =
      StreamController<Set<String>>.broadcast();
  bool _mic = true;
  bool connected = false;
  bool disconnected = false;
  String? connectedUrl;

  @override
  Stream<Set<String>> get speakersStream => _ctrl.stream;

  @override
  void Function()? onDisconnected;

  @override
  bool get micOn => _mic;

  @override
  Future<void> connect(String url, String token) async {
    connected = true;
    connectedUrl = url;
  }

  @override
  Future<void> setMic(bool on) async {
    _mic = on;
  }

  @override
  Future<void> disconnect() async {
    disconnected = true;
  }

  void emitSpeakers(Set<String> ids) => _ctrl.add(ids);
}

VoiceRoomService readyService({
  required FakeFetcher fetcher,
  required FakeConnection conn,
  bool micGranted = true,
}) {
  return VoiceRoomService(
    initialConfig: const VoiceConfig(
      enabled: true,
      tokenEndpoint: 'https://fn.local/livekit-token',
      gatewayKey: 'anon-key',
    ),
    fetcher: fetcher,
    connectionFactory: () => conn,
    micPermission: () async => micGranted,
  );
}

void main() {
  group('اشتقاق اسم الغرفة', () {
    test('بيتلزق على lamma-voice- قبل الكود زي الويب بالظبط', () {
      expect(voiceRoomNameFor('ABC123'), 'lamma-voice-ABC123');
      expect(voiceRoomNameFor('XYZ789'), 'lamma-voice-XYZ789');
    });
  });

  group('بوابة الإعدادات (VoiceConfig.isReady)', () {
    test('الافتراضي: مش جاهز', () {
      expect(const VoiceConfig().isReady, isFalse);
    });
    test('متفعل بس من غير نقطة نهاية: مش جاهز', () {
      expect(const VoiceConfig(enabled: true).isReady, isFalse);
    });
    test('نقطة نهاية بس من غير تفعيل: مش جاهز', () {
      expect(
        const VoiceConfig(tokenEndpoint: 'https://fn.local').isReady,
        isFalse,
      );
    });
    test('تفعيل + نقطة نهاية: جاهز', () {
      expect(
        const VoiceConfig(
          enabled: true,
          tokenEndpoint: 'https://fn.local',
        ).isReady,
        isTrue,
      );
    });
  });

  group('الخدمة وهي مش متفعلة', () {
    test('الدخول بيرجع notConfigured ومفيش أي نداء شبكة', () async {
      final fetcher = FakeFetcher();
      final svc = VoiceRoomService(
        fetcher: fetcher,
        connectionFactory: () => FakeConnection(),
        micPermission: () async => true,
      );
      final r = await svc.join(code: 'ABC123', identity: 'p1', name: 'محمد');
      expect(r, VoiceJoinResult.notConfigured);
      expect(svc.joined, isFalse);
      expect(fetcher.calls, 0);
    });
  });

  group('الخدمة وهي جاهزة', () {
    test('دخول ناجح: توكن باسم الغرفة المشتق، اتصال، مايك، متكلمين', () async {
      final fetcher = FakeFetcher();
      final conn = FakeConnection();
      final svc = readyService(fetcher: fetcher, conn: conn);
      final r = await svc.join(code: 'ABC123', identity: 'p1', name: 'محمد');
      expect(r, VoiceJoinResult.joined);
      expect(svc.joined, isTrue);
      expect(svc.micOn, isTrue);
      expect(fetcher.lastRoom, 'lamma-voice-ABC123');
      expect(fetcher.lastIdentity, 'p1');
      expect(conn.connected, isTrue);
      expect(conn.connectedUrl, 'wss://fake.livekit.cloud');

      conn.emitSpeakers({'p2', 'p3'});
      await pumpEventQueue();
      expect(svc.speakers, {'p2', 'p3'});

      await svc.toggleMic();
      expect(svc.micOn, isFalse);
      await svc.toggleMic();
      expect(svc.micOn, isTrue);

      await svc.leave();
      expect(svc.joined, isFalse);
      expect(svc.speakers, isEmpty);
      expect(conn.disconnected, isTrue);
    });

    test('فشل جلب التوكن: failed ومفيش دخول', () async {
      final fetcher = FakeFetcher()..fail = true;
      final svc = readyService(fetcher: fetcher, conn: FakeConnection());
      final r = await svc.join(code: 'ABC123', identity: 'p1', name: 'محمد');
      expect(r, VoiceJoinResult.failed);
      expect(svc.joined, isFalse);
    });

    test('إذن المايك مرفوض: failed والتوكن ما اتطلبش أصلًا', () async {
      final fetcher = FakeFetcher();
      final svc = readyService(
        fetcher: fetcher,
        conn: FakeConnection(),
        micGranted: false,
      );
      final r = await svc.join(code: 'ABC123', identity: 'p1', name: 'محمد');
      expect(r, VoiceJoinResult.failed);
      expect(fetcher.calls, 0);
      expect(svc.joined, isFalse);
    });

    test('انفصال تلقائي من الخادم بينضف الحالة', () async {
      final conn = FakeConnection();
      final svc = readyService(fetcher: FakeFetcher(), conn: conn);
      await svc.join(code: 'ABC123', identity: 'p1', name: 'محمد');
      expect(svc.joined, isTrue);
      conn.onDisconnected?.call();
      await pumpEventQueue();
      expect(svc.joined, isFalse);
      expect(conn.disconnected, isTrue);
    });
  });

  group('بوابات المتحكم (GameController.joinVoice)', () {
    GameController inRoom({bool demo = false}) {
      final c = GameController();
      c.toastHandler = (_) {};
      c.demoMode = demo;
      c.roomCode = demo ? 'DEMO' : 'ABC123';
      c.me = const PlayerInfo(
        id: 'p1',
        name: 'محمد',
        emoji: '🦁',
        color: '#c65a33',
        host: true,
      );
      return c;
    }

    test('الديمو: رسالة الروم للأونلاين بس، ومفيش دخول', () async {
      final c = inRoom(demo: true);
      String? toast;
      c.toastHandler = (m) => toast = m;
      await c.joinVoice();
      expect(toast, contains('أونلاين'));
      expect(c.voice.joined, isFalse);
    });

    test('غرفة حقيقية والروم مش متفعل: «هيتفعل قريب» ومفيش دخول', () async {
      final c = inRoom();
      String? toast;
      c.toastHandler = (m) => toast = m;
      await c.joinVoice();
      expect(toast, 'الروم الصوتي هيتفعل قريب 🎙️');
      expect(c.voice.joined, isFalse);
    });

    test('شاشة العرض ما تدخلش الروم أبدًا', () async {
      final c = inRoom();
      c.isDisplay = true;
      String? toast;
      c.toastHandler = (m) => toast = m;
      await c.joinVoice();
      expect(toast, isNull);
      expect(c.voice.joined, isFalse);
    });
  });
}
