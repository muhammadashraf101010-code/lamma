// ============================================================
// لمّة — المنصة والألقاب: أعلى 3 على درجات مرتفعة، حفلة ألقاب
// نهاية اللعبة (نفس ألقاب الويب بالحرف)، والترتيب النهائي.
// ============================================================
import 'package:material_ui/material_ui.dart';

import '../game/controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/confetti.dart';
import '../widgets/voice_toggle_button.dart';

List<Map<String, dynamic>> _mapsOf(Object? v) {
  if (v is List) {
    return [
      for (final e in v)
        if (e is Map) e.map((k, val) => MapEntry(k.toString(), val)),
    ];
  }
  return const [];
}

int _intOf(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

class PodiumScreen extends StatefulWidget {
  const PodiumScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<PodiumScreen> createState() => _PodiumScreenState();
}

class _PodiumScreenState extends State<PodiumScreen> {
  int _burst = 0;
  bool _fired = false;

  GameController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_fired && mounted) {
        _fired = true;
        setState(() => _burst++);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lamma;
    final s = _c.gameState ?? const {};
    final standings = _mapsOf(s['standings']);
    final awards = _mapsOf(s['awards']);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'النتيجة النهائية 🎊',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.fg,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _podium(context, standings),
                  const SizedBox(height: 22),
                  for (final a in awards) ...[
                    _awardCard(context, a),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'الترتيب الكامل',
                    style: TextStyle(
                      color: c.fg,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final st in standings) ...[
                    _finalRow(context, st),
                    const SizedBox(height: 7),
                  ],
                  const SizedBox(height: 16),
                  if (_c.isHost)
                    FilledButton(
                      onPressed: () => _c.startGame(_c.settings),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: const Text('نلعب تاني 🔁'),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => _c.leaveRoom(),
                    child: const Text('ارجع للرئيسية'),
                  ),
                ],
              ),
            ),
            Positioned.fill(child: ConfettiOverlay(burst: _burst)),
            const Positioned(top: 6, left: 12, child: VoiceLinesToggleButton()),
          ],
        ),
      ),
    );
  }

  Widget _podium(BuildContext context, List<Map<String, dynamic>> standings) {
    final c = context.lamma;
    if (standings.isEmpty) return const SizedBox.shrink();
    final top = standings.take(3).toList();
    // الترتيب البصري: فضي، ذهبي، برونزي (نفس الويب)
    final order = <Map<String, dynamic>>[
      if (top.length > 1) top[1],
      top[0],
      if (top.length > 2) top[2],
    ];
    double heightOf(int rank) => switch (rank) {
      1 => 104,
      2 => 72,
      _ => 52,
    };
    Color barColor(int rank) => switch (rank) {
      1 => c.gold,
      2 => const Color(0xFFB9B0A2),
      _ => const Color(0xFFB07B4F),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final p in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  if (_intOf(p['rank']) == 1)
                    const Text('👑', style: TextStyle(fontSize: 26)),
                  AvatarBall(
                    emoji: p['emoji']?.toString() ?? '🙂',
                    colorHex: p['color']?.toString() ?? '#8a6d3b',
                    size: _intOf(p['rank']) == 1 ? 62 : 50,
                    ring: _intOf(p['rank']) == 1,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p['name']?.toString() ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.fg,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${p['score']} نقطة',
                    style: TextStyle(color: c.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: heightOf(_intOf(p['rank'])),
                    decoration: BoxDecoration(
                      color: barColor(_intOf(p['rank']))
                          .withValues(alpha: 0.85),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                    ),
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${p['rank']}',
                      style: TextStyle(
                        color: c.goldInk,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _awardCard(BuildContext context, Map<String, dynamic> a) {
    final c = context.lamma;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.gold.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Text(
            a['emoji']?.toString() ?? '🏆',
            style: const TextStyle(fontSize: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${a['title']}: ${a['who']}',
                  style: TextStyle(
                    color: c.fg,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a['detail']?.toString() ?? '',
                  style: TextStyle(color: c.muted, fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _finalRow(BuildContext context, Map<String, dynamic> st) {
    final c = context.lamma;
    final isMe = _c.me?.id == st['id'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isMe ? c.surface2 : c.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: isMe ? c.gold : c.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${st['rank']}',
              style: TextStyle(
                color: c.gold,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          AvatarBall(
            emoji: st['emoji']?.toString() ?? '🙂',
            colorHex: st['color']?.toString() ?? '#8a6d3b',
            size: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${st['name']}${isMe ? ' (ده انت)' : ''}',
              style: TextStyle(
                color: c.fg,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          StreakFlame(streak: _intOf(st['streak'])),
          const SizedBox(width: 8),
          CountUpText(
            value: _intOf(st['score']),
            style: TextStyle(
              color: c.fg,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
