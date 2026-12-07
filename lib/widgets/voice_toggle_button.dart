// ============================================================
// لمّة — زر نطق الجمل: 🔊 شغال / 🔇 صامت
// زر مستقل تمامًا عن كتم المؤثرات الصوتية؛ بيحكم صوت الجمل
// الشخصية بس، واختيار كل لاعب بيتحفظ على تليفونه هو.
// ============================================================
import 'package:material_ui/material_ui.dart';

import '../audio/voice_lines.dart';
import '../theme.dart';

class VoiceLinesToggleButton extends StatefulWidget {
  const VoiceLinesToggleButton({super.key, this.service});

  /// للاختبارات أو التضمين الخاص — الافتراضي خدمة اللعبة.
  final VoiceLineSpeaker? service;

  @override
  State<VoiceLinesToggleButton> createState() => _VoiceLinesToggleButtonState();
}

class _VoiceLinesToggleButtonState extends State<VoiceLinesToggleButton> {
  bool _busy = false;

  VoiceLineSpeaker get _service => widget.service ?? VoiceLines.instance;

  Future<void> _toggle() async {
    if (_busy) return;
    final next = !_service.enabled;
    setState(() => _busy = true);
    try {
      await _service.setEnabled(next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lamma;
    final enabled = _service.enabled;
    return DecoratedBox(
      decoration: BoxDecoration(
        // لون أزرار الويب الثابتة: rgba(34,21,10,0.72).
        color: const Color(0xB822150A),
        shape: BoxShape.circle,
        border: Border.all(color: enabled ? c.gold : c.line),
      ),
      child: IconButton(
        key: const ValueKey('voice-lines-toggle'),
        onPressed: _busy ? null : _toggle,
        icon: Text(enabled ? '🔊' : '🔇', style: const TextStyle(fontSize: 20)),
        tooltip: enabled ? 'كتم نطق الجمل' : 'تشغيل نطق الجمل',
        constraints: const BoxConstraints.tightFor(width: 46, height: 46),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
