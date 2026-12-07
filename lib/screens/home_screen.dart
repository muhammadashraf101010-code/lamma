// ============================================================
// لمّة — الشاشة الرئيسية: صورة العيلة، كارت المضيف، فورم الهوية
// (اسم + رمز + لون)، وإنشاء/انضمام/تجربة/شاشة عرض.
// نفس نصوص وترتيب نسخة الويب.
// ============================================================
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../data/lines.dart';
import '../game/controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/voice_toggle_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();
  String _emoji = '🦁';
  String _color = '#d9a521';
  bool _muted = Sfx.instance.muted;

  GameController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    final saved = _c.savedIdentity;
    if ((saved['name'] ?? '').isNotEmpty) _nameCtrl.text = saved['name']!;
    if (kEmojis.contains(saved['emoji'])) _emoji = saved['emoji']!;
    if (kColors.contains(saved['color'])) _color = saved['color']!;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  bool _validateName() {
    if (_nameCtrl.text.trim().isEmpty) {
      _c.toastHandler?.call('اكتب اسمك الأول يا وحش 😄');
      return false;
    }
    return true;
  }

  /// نسخ نص مشاركة الكود الجاهز (نفس سلوك نسخة الويب).
  Future<void> _copyCreateCode() async {
    Sfx.instance.click();
    final code = _c.ensurePendingCode();
    try {
      await Clipboard.setData(ClipboardData(text: shareTextFor(code)));
      _c.toastHandler?.call('اتنسخ الكود 📋 ابعته للعيلة في أي حتة');
    } catch (_) {
      _c.toastHandler?.call('الكود هو: $code — اكتبه وابعته بنفسك 📋');
    }
  }

  /// مشاركة الكود: مفيش إضافة مشاركة نظام في المشروع، فالمشاركة
  /// هنا = نسخ نفس نص المشاركة (الويب بيستخدم مشاركة النظام أو
  /// واتساب؛ النسخ بيوصّل لنفس النتيجة من أي تطبيق).
  Future<void> _shareCreateCode() => _copyCreateCode();

  /// تدوير الكود الجاهز قبل فتح الغرفة.
  void _newCreateCode() {
    Sfx.instance.click();
    _c.refreshPendingCode();
  }

  Future<void> _toggleMute() async {
    await Sfx.instance.setMuted(!Sfx.instance.muted);
    setState(() => _muted = Sfx.instance.muted);
    if (!_muted) Sfx.instance.click();
  }

  Future<void> _openDisplayDialog() async {
    final codeCtrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('📺 شاشة التلفزيون'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'اكتب كود الغرفة والسؤال هيكبر على الشاشة دي، والموبايلات للإجابة بس',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: codeCtrl,
              maxLength: 6,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'كود الغرفة',
                counterText: '',
              ),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, codeCtrl.text),
            child: const Text('افتح الشاشة'),
          ),
        ],
      ),
    );
    if (code != null && code.trim().isNotEmpty) {
      await _c.openDisplay(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lamma;
    final busy = _c.busy;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // زرار كتم الصوت: دايرة 46 زي أزرار الويب الثابتة فوق.
                  Material(
                    color: const Color(0xB822150A),
                    shape: CircleBorder(
                      side: BorderSide(color: c.line),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _toggleMute,
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Center(
                          child: Text(
                            _muted ? '🔇' : '🔊',
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const VoiceLinesToggleButton(),
                ],
              ),
              const SizedBox(height: 10),
              _hero(context),
              const SizedBox(height: 14),
              _familyCover(context),
              const SizedBox(height: 14),
              _hostCard(context),
              const SizedBox(height: 12),
              Text(
                'ليالي الشتا طويلة… بس مع العيلة بتعدّي في ضحكة ❤️ كل واحد ماسك موبايله، وكلنا قاعدين في لعبة واحدة',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 18, height: 1.9),
              ),
              const SizedBox(height: 18),
              _identityCard(context),
              const SizedBox(height: 16),
              _createCodeCard(context),
              const SizedBox(height: 16),
              GradientButton(
                kind: GradientButtonKind.gold,
                minHeight: 62,
                fontSize: 19,
                onPressed: busy
                    ? null
                    : () {
                        if (_validateName()) {
                          _c.createRoom(_nameCtrl.text.trim(), _emoji, _color);
                        }
                      },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🚪'),
                    SizedBox(width: 8),
                    Text('افتح الغرفة وادخل'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _codeCtrl,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (v) {
                          final up = v.toUpperCase();
                          if (up != v) {
                            _codeCtrl.value = _codeCtrl.value.copyWith(
                              text: up,
                              selection: TextSelection.collapsed(
                                offset: up.length,
                              ),
                            );
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'كود الغرفة',
                          hintText: 'ABC123',
                          counterText: '',
                        ),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GradientButton(
                        kind: GradientButtonKind.teal,
                        minHeight: 62,
                        fontSize: 19,
                        onPressed: busy
                            ? null
                            : () {
                                if (_validateName()) {
                                  _c.joinRoom(
                                    _codeCtrl.text,
                                    _nameCtrl.text.trim(),
                                    _emoji,
                                    _color,
                                  );
                                }
                              },
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('🚪'),
                            SizedBox(width: 8),
                            Text('عندي كود… دخلّني اللعبة'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GradientButton(
                kind: GradientButtonKind.ghost,
                minHeight: 62,
                fontSize: 19,
                onPressed: busy ? null : _c.startDemo,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🤖'),
                    SizedBox(width: 8),
                    Text('جرّب لوحدك الأول — مع روبوتات'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              GradientButton(
                kind: GradientButtonKind.ghost,
                onPressed: busy ? null : _openDisplayDialog,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('📺'),
                    SizedBox(width: 8),
                    Text('شاشة التلفزيون — لما نكون متجمعين'),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'افتحها على التلفزيون أو اللابتوب: السؤال بيكبر هناك، والموبايلات للإجابة بس',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              if (busy) ...[
                const SizedBox(height: 16),
                const Center(child: CircularProgressIndicator()),
              ],
              const SizedBox(height: 18),
              Text(
                'كود واسم وضحكة حلوة ✨',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    // هيرو الويب: رسمة دافية ورا الاسم بشفافية 0.36 وبتدوب لتحت،
    // والاسم نفسه بتدرّج (أبيض كريمي → دهبي) كبير وعريض.
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.36,
              child: Image.asset(
                'assets/images/hero-art.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
          // دوبان الرسمة في الخلفية من تحت (mask الويب)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    LammaColors.calm.bg.withValues(alpha: 0.55),
                    LammaColors.calm.bg,
                  ],
                  stops: const [0.35, 0.75, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 30),
            child: Column(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 6),
                // اسم اللعبة نص بس — شخصية المضيف مكانها الانترو بس
                ShaderMask(
                  shaderCallback: (rect) => logoGradient.createShader(rect),
                  child: const Text(
                    'لمّة',
                    style: TextStyle(
                      fontSize: 80,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.15,
                      shadows: [
                        Shadow(
                          color: Color(0x73000000),
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// صورة العيلة: عنصر لوحده تحت الهيرو زي الويب — بتتعرض كاملة
  /// من غير قص (نسبة 4:3 الطبيعية)، إطار دهبي وظل وحلقة فاتحة.
  Widget _familyCover(BuildContext context) {
    final c = context.lamma;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: c.gold.withValues(alpha: 0.4),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 36,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.04),
            spreadRadius: 6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Image.asset('assets/images/family.jpg', fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _hostCard(BuildContext context) {
    final c = context.lamma;
    // كارت المضيف في الويب: حبّة (pill) في النص مش كارت بعرض الشاشة.
    return Center(
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 20, 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          border: Border.all(color: c.gold.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.gold.withValues(alpha: 0.55),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/host.jpg',
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '🎤 مضيف اللمة',
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
                Text(
                  'محمد',
                  style: TextStyle(
                    color: c.fg,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// كارت الكود الجاهز: الكود بيظهر للمضيف من أول ما يفتح
  /// الشاشة — ينسخه أو يشاركه أو يدوّره، وبعدين يفتح الغرفة
  /// بنفس الكود (نفس صندوق نسخة الويب في صفحة الإنشاء).
  Widget _createCodeCard(BuildContext context) {
    final c = context.lamma;
    final code = _c.ensurePendingCode();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ده كود غرفتك — ابعته للعيلة من دلوقتي 👇',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Text(
              code,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 54,
                fontWeight: FontWeight.w800,
                letterSpacing: 11,
                color: c.gold,
                shadows: [
                  Shadow(
                    color: c.goldDeep.withValues(alpha: 0.22),
                    blurRadius: 22,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _copyCreateCode,
                    child: const Text(
                      '📋 انسخ الكود',
                      style: TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _shareCreateCode,
                    child: const Text(
                      '📤 شارك الكود',
                      style: TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _newCreateCode,
                    child: const Text(
                      '🎲 كود جديد',
                      style: TextStyle(fontSize: 13.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'الكود جاهز قبل ما تدخل… شاركه الأول، وبعدين افتح الغرفة وادخل، والعيلة هتلحقك بيه',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _identityCard(BuildContext context) {
    final c = context.lamma;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              maxLength: 16,
              decoration: const InputDecoration(
                labelText: 'هتناديك بإيه في اللعبة؟',
                hintText: 'مثال: أبو أحمد',
                counterText: '',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                AvatarBall(emoji: _emoji, colorHex: _color, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameCtrl.text.trim().isEmpty
                            ? 'اسمك هيبان هنا'
                            : _nameCtrl.text.trim(),
                        style: TextStyle(
                          color: c.fg,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'ده شكلك وانت داخل القعدة',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('اختار رمزك', style: TextStyle(color: c.muted, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kEmojis)
                  GestureDetector(
                    onTap: () {
                      Sfx.instance.click();
                      setState(() => _emoji = e);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _emoji == e ? c.gold : c.line,
                          width: _emoji == e ? 2.2 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(e, style: const TextStyle(fontSize: 22)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('واختار لونك', style: TextStyle(color: c.muted, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final col in kColors)
                  GestureDetector(
                    onTap: () {
                      Sfx.instance.click();
                      setState(() => _color = col);
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hexColor(col),
                        border: Border.all(
                          color: _color == col ? c.gold : c.line,
                          width: _color == col ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
