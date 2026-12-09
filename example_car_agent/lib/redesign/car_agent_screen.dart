// Screen 8 · Car agent, one live car (React Native: src/redesign/CarAgentScreen.tsx): header with Parked / Driving, a status banner, the car
// seen from above with temperatures / fan / fuel / volume / doors beside it, the last message card (what was heard, what ran, the reply,
// outcome + model score), suggestion chips + text input in development builds, and the settings sheet (conversation mode, model,
// Local confidence).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../car/car_state.dart';
import '../conversation/conversation_controller.dart';
import '../conversation/conversation_settings.dart';
import '../conversation/conversation_settings_panel.dart';
import '../local_llm/confidence.dart';
import 'car3d_view.dart';
import 'privacy_policy_link.dart';
import 'theme.dart';

const _suggestionsPt = [
  'Abre o vidro do motorista',
  'Tô com frio',
  'Abre o teto',
  'Me leva pra casa',
  'Liga pra Ana',
  'Abre o porta-malas',
  'Coloca o ar em 19',
  'Luz ambiente azul',
  'Abre a porta traseira esquerda',
  'Tranca o carro',
  'Toca Anitta',
  'Quanto tem de combustível?',
  'Desembaça o vidro',
  'Volume 20',
];
const _suggestionsEn = [
  'Open the driver window',
  "I'm cold",
  'Open the sunroof',
  'Take me home',
  'Call Ana',
  'Open the trunk',
  'Set the AC to 19',
  'Ambient light blue',
  'Open the rear left door',
  'Lock the car',
  'Play Anitta',
  'How much fuel do I have?',
  'Defrost the windshield',
  'Volume 20',
];

(String, String)? _banner(CarState s) {
  if (s.call != null) return ('Calling ${s.call}', 'Phone');
  if (s.destination != null) {
    return (
      '→ ${s.destination}',
      s.avoid.isNotEmpty ? 'avoid ${s.avoid.join(', ')}' : 'Navigation',
    );
  }
  if (s.radio != null) return ('♪ ${s.radio}', 'Radio');
  if (s.media != null) return ('♪ ${s.media}', s.source);
  if (s.scenario != null) {
    return ('${s.scenario!.replaceAll('_', ' ')} mode', '');
  }
  return null;
}

class CarAgentScreen extends StatefulWidget {
  const CarAgentScreen({
    super.key,
    required this.language,
    required this.voice,
    required this.wakePhrase,
    required this.heard,
    required this.reply,
    required this.working,
    required this.ignored,
    required this.modelName,
    required this.localConfidence,
    required this.lastTurn,
    required this.onBack,
    required this.onResetChat,
    required this.onChangeModel,
    required this.onChangeConfidence,
    required this.conversation,
    required this.onChangeConversation,
    required this.conversationPhase,
    required this.onTapToTalk,
    this.onSendText,
  });
  final String language;
  final String voice;
  final String wakePhrase;
  final String heard;
  final String reply;
  final bool working;
  final bool ignored;
  final String modelName;
  final ConfidenceSettings localConfidence;
  final TurnInfo lastTurn;
  final VoidCallback onBack;
  final VoidCallback onResetChat;
  final VoidCallback onChangeModel;
  final ValueChanged<ConfidenceSettings> onChangeConfidence;

  /// Conversation mode (lib/conversation): the settings and where the conversation is now.
  final ConversationSettings conversation;
  final ValueChanged<ConversationSettings> onChangeConversation;
  final ConversationPhase conversationPhase;

  /// The microphone: wakes a sleeping conversation, or stops the agent and listens.
  final VoidCallback onTapToTalk;

  /// Dev aid: sends text through the same path as a final speech transcript.
  final ValueChanged<String>? onSendText;
  @override
  State<CarAgentScreen> createState() => _CarAgentScreenState();
}

class _CarAgentScreenState extends State<CarAgentScreen> {
  final _text = TextEditingController();
  bool _settingsOpen = false;
  // The sheet edits a draft; nothing changes in the app until Save (Cancel or a tap outside drops the draft).
  late ConversationSettings _draftConversation = widget.conversation;
  late ConfidenceSettings _draftConfidence = widget.localConfidence;

  bool get _conversationDirty => _draftConversation != widget.conversation;
  bool get _confidenceDirty =>
      jsonEncode(_draftConfidence.toJson()) !=
      jsonEncode(widget.localConfidence.toJson());
  bool get _settingsDirty => _conversationDirty || _confidenceDirty;

  void _openSettings() => setState(() {
    _draftConversation = widget.conversation;
    _draftConfidence = widget.localConfidence;
    _settingsOpen = true;
  });

  void _saveSettings() {
    if (_conversationDirty) widget.onChangeConversation(_draftConversation);
    if (_confidenceDirty) widget.onChangeConfidence(_draftConfidence);
    setState(() => _settingsOpen = false);
  }

  @override
  void initState() {
    super.initState();
    Car.instance.addListener(_carChanged);
  }

  @override
  void dispose() {
    Car.instance.removeListener(_carChanged);
    _text.dispose();
    super.dispose();
  }

  void _carChanged() {
    if (mounted) setState(() {});
  }

  void _send(String value) {
    final t = value.trim();
    if (t.isEmpty || widget.onSendText == null) return;
    FocusScope.of(context).unfocus();
    _text.clear();
    widget.onSendText!(t);
  }

  /// One stat tile of the row at the bottom of the 3D car (label in capitals, the value below).
  Widget _stat(String label, String value, {Color? color, int flex = 10}) => Expanded(
    flex: flex,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.border),
        color: const Color(0xC7080D0B),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            style: inter(9, FontWeight.w700, C.text2, letterSpacing: 1.1),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: inter(15, FontWeight.w700, color ?? C.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _iconButton(String label, IconData icon, VoidCallback onTap) =>
      Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: C.l3),
              color: C.carbon,
            ),
            child: Icon(icon, size: 19, color: C.text),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget;
    final s = Car.instance.state;
    final actions = Car.instance.actions;
    final latest = actions.isEmpty ? null : actions.last;
    final pt = p.language == 'pt-BR';
    final sb = MediaQuery.of(context).padding.top;
    final pop = _banner(s);
    final openDoors = s.doors.values.where((d) => d == 'open').length;
    final anyLock = s.doorLocks.values.any((v) => v);
    final doorsLabel = openDoors > 0
        ? '$openDoors open'
        : s.locked
        ? 'Locked'
        : anyLock
        ? 'Part locked'
        : 'Unlocked';
    final blocked = latest != null && !latest.ok;
    final title = p.working
        ? 'Working…'
        : p.ignored
        ? 'Ignored'
        : latest != null
        ? '${blocked ? 'Blocked: ' : ''}${latest.summary.isEmpty ? '' : latest.summary[0].toUpperCase() + latest.summary.substring(1)}'
        : 'Ready';
    final pool = pt ? _suggestionsPt : _suggestionsEn;
    final k = (actions.length * 3) % pool.length;
    final chips = [for (var i = 0; i < 3; i++) pool[(k + i) % pool.length]];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: C.bg,
        child: Stack(
          children: [
            Column(
              children: [
                // header: a deep blue glow at the top, the agent badge, "Car Agent · On-device"
                Container(
                  height: 56 + sb,
                  padding: EdgeInsets.only(top: sb, left: 10, right: 10),
                  decoration: const BoxDecoration(
                    color: C.bg,
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 1.2,
                      colors: [Color(0xFF1D2550), Color(0xFF0C0F14)],
                      stops: [0, 0.75],
                    ),
                    border: Border(bottom: BorderSide(color: C.mint)),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x2E4C6FE0),
                        offset: Offset(0, 4),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Row(
                        children: [
                          Semantics(
                            button: true,
                            label: 'Back',
                            child: GestureDetector(
                              onTap: p.onBack,
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(
                                  Icons.chevron_left_rounded,
                                  color: C.text,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF4C6FE0), width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x994C6FE0),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const CustomPaint(painter: _VoiceBarsPainter()),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Car Agent',
                                  style: inter(15, FontWeight.w700, C.text),
                                ),
                                Text(
                                  'On-device',
                                  style: inter(11, FontWeight.w400, C.text2),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: C.l3),
                              color: C.carbon,
                            ),
                            child: Row(
                              children: [
                                for (final driving in const [false, true])
                                  Semantics(
                                    inMutuallyExclusiveGroup: true,
                                    checked: s.driving == driving,
                                    button: true,
                                    child: GestureDetector(
                                      onTap: () =>
                                          Car.instance.setDriving(driving),
                                      child: Container(
                                        height: 38,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            9,
                                          ),
                                          color: s.driving == driving
                                              ? C.emerald
                                              : null,
                                        ),
                                        child: Text(
                                          driving ? 'Driving' : 'Parked',
                                          style: inter(
                                            13,
                                            FontWeight.w600,
                                            s.driving == driving
                                                ? C.onPrimary
                                                : C.tag,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // status banner, reset, settings
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        Expanded(
                          child: pop == null
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFF2E3548)),
                                    color: const Color(0xFF141824),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFF4A5470),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          '${s.driving ? 'Driving' : 'Parked'} · all on-device',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: inter(13, FontWeight.w600, C.text),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: C.mint),
                                      color: primaryTint(0.12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: primaryTint(0.3),
                                          blurRadius: 12,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: C.mint,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            pop.$1,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: inter(
                                              13,
                                              FontWeight.w600,
                                              C.text,
                                            ),
                                          ),
                                        ),
                                        if (pop.$2.isNotEmpty)
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 120,
                                            ),
                                            child: Text(
                                              pop.$2,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: inter(
                                                12,
                                                FontWeight.w400,
                                                C.text2,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 8),
                        _iconButton(
                          'Reset car and chat',
                          Icons.refresh_rounded,
                          () {
                            Car.instance.reset();
                            p.onResetChat();
                          },
                        ),
                        const SizedBox(width: 8),
                        _iconButton(
                          'Settings: conversation, model and local confidence',
                          Icons.tune_rounded,
                          _openSettings,
                        ),
                      ],
                    ),
                  ),
                ),
                // the 3D car, the stats in a row at its bottom
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Car3DView(
                      paused: p.working,
                      child: Positioned(
                        left: 10,
                        right: 10,
                        bottom: 8,
                        child: IgnorePointer(
                          child: Row(
                            children: [
                              _stat('Driver', '${s.temperature['driver']}°'),
                              const SizedBox(width: 6),
                              _stat('Pass.', '${s.temperature['passenger']}°'),
                              const SizedBox(width: 6),
                              _stat('Fan', '${s.fan}'),
                              const SizedBox(width: 6),
                              _stat('Vol', s.muted ? 'Muted' : '${s.volume}'),
                              const SizedBox(width: 6),
                              _stat(
                                'Doors',
                                doorsLabel,
                                color: openDoors > 0 || s.locked ? C.mint : null,
                                flex: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // the last message: what was heard, what ran (and the tool call), the reply
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  constraints: const BoxConstraints(minHeight: 72),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: blocked
                          ? const Color(0xCCF59E0B)
                          : latest != null || p.heard.isNotEmpty
                          ? C.mint
                          : const Color(0xFF272E40),
                    ),
                    color: const Color(0xF2141824),
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'You: ',
                            children: [
                              TextSpan(
                                text: p.heard.isEmpty ? '—' : p.heard,
                                style: inter(12, FontWeight.w500, C.text),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inter(12, FontWeight.w400, C.text2),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: inter(
                            17,
                            FontWeight.w800,
                            blocked && !p.working ? C.warning2 : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          latest != null ? _callText(latest) : 'Tap a suggestion or type below',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Color(0xFFD1D5DB)),
                        ),
                        if (p.reply.isNotEmpty && !p.ignored) ...[
                          const SizedBox(height: 3),
                          Text(
                            '${p.voice}: ${p.reply}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: inter(
                              12,
                              FontWeight.w400,
                              C.mintLight,
                              height: 16,
                            ),
                          ),
                        ],
                        if (!p.working && p.lastTurn.low) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Held back · ${p.lastTurn.value != null ? 'score ${p.lastTurn.value!.toStringAsFixed(2)}' : 'low score'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: inter(12, FontWeight.w500, C.warning2),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // what the microphone is doing and what to say (every build: "Say “Hey DaVoice” before each request" when asleep)
                Semantics(
                  button: conversationTapEnabled(p.conversationPhase),
                  label: p.conversationPhase == ConversationPhase.asleep
                      ? 'Tap to talk'
                      : 'Microphone',
                  child: GestureDetector(
                    onTap: conversationTapEnabled(p.conversationPhase)
                        ? p.onTapToTalk
                        : null,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        8,
                        12,
                        p.onSendText != null && kDebugMode
                            ? 0
                            : 16 + MediaQuery.of(context).padding.bottom,
                      ),
                      child: _WakeWordGlow(
                        on: p.conversationPhase == ConversationPhase.asleep,
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: C.mint, width: 1.5),
                            color: const Color(0xFF1A2622),
                            boxShadow:
                                p.conversationPhase == ConversationPhase.asleep
                                ? const [] // the pulsing ring glows instead
                                : const [
                                    BoxShadow(
                                      color: Color(0x66344FAA),
                                      blurRadius: 16,
                                    ),
                                  ],
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mic_none_rounded,
                                color: C.mint,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _HintText(
                                  text: conversationHint(
                                    p.conversationPhase,
                                    p.wakePhrase,
                                    p.conversation.wakeWord,
                                  ),
                                  wakePhrase: p.wakePhrase,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // debug builds: chips + typed input under the voice hint
                if (p.onSendText != null && kDebugMode)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      8,
                      12,
                      16 + MediaQuery.of(context).padding.bottom,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (var i = 0; i < chips.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: GestureDetector(
                                  onTap: p.working
                                      ? null
                                      : () => _send(chips[i]),
                                  child: Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: C.tileBorder),
                                      color: C.carbon,
                                    ),
                                    child: Text(
                                      chips[i],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: inter(
                                        12,
                                        FontWeight.w600,
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 56,
                          padding: const EdgeInsets.only(left: 14, right: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: C.mint, width: 1.5),
                            color: const Color(0xFF1A2622),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66344FAA),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Semantics(
                                button: true,
                                label:
                                    p.conversationPhase ==
                                        ConversationPhase.asleep
                                    ? 'Tap to talk'
                                    : 'Microphone',
                                child: GestureDetector(
                                  onTap: p.onTapToTalk,
                                  child: Icon(
                                    p.conversationPhase ==
                                            ConversationPhase.asleep
                                        ? Icons.mic_off_rounded
                                        : Icons.mic_none_rounded,
                                    color:
                                        p.conversationPhase ==
                                            ConversationPhase.asleep
                                        ? C.text2
                                        : C.mint,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _text,
                                  enabled: !p.working,
                                  onSubmitted: _send,
                                  textInputAction: TextInputAction.send,
                                  style: inter(15, FontWeight.w400, C.text),
                                  cursorColor: C.mint,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    hintText: 'What the driver says…',
                                    hintStyle: inter(
                                      15,
                                      FontWeight.w400,
                                      C.text2,
                                    ),
                                  ),
                                ),
                              ),
                              Semantics(
                                button: true,
                                label: 'Send',
                                child: GestureDetector(
                                  onTap: () => _send(_text.text),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: kPrimaryGradient,
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: C.onPrimary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (_settingsOpen)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _settingsOpen = false),
                  child: ColoredBox(
                    color: const Color(0x73000000),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(12, sb + 112, 12, 12),
                        child: GestureDetector(
                          onTap: () {},
                          child: Container(
                            constraints: BoxConstraints(
                              maxHeight:
                                  (MediaQuery.of(context).size.height -
                                          sb -
                                          136)
                                      .clamp(240.0, double.infinity),
                            ),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: C.titanium),
                              color: C.panel,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x99000000),
                                  offset: Offset(0, 12),
                                  blurRadius: 30,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Flexible(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'CONVERSATION',
                                          style: inter(
                                            11,
                                            FontWeight.w700,
                                            C.mint,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        ConversationSettingsPanel(
                                          value: _draftConversation,
                                          onChanged: (v) => setState(
                                            () => _draftConversation = v,
                                          ),
                                          wakePhrase: p.wakePhrase,
                                          theme: const ConversationPanelTheme(
                                            text: C.text,
                                            text2: C.text2,
                                            accent: C.mint,
                                            selectedBg: C.selectedBg,
                                            control: C.carbon,
                                            controlBorder: C.controlBorder,
                                            fontFamily: kFont,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        const Divider(
                                          height: 1,
                                          color: C.titanium,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'MODEL',
                                          style: inter(
                                            11,
                                            FontWeight.w700,
                                            C.mint,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Model',
                                                    style: inter(
                                                      14,
                                                      FontWeight.w600,
                                                      C.text,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    p.modelName.isEmpty
                                                        ? '…'
                                                        : p.modelName,
                                                    maxLines: 2,
                                                    style: inter(
                                                      12,
                                                      FontWeight.w400,
                                                      C.text2,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: p.working
                                                  ? null
                                                  : () {
                                                      setState(
                                                        () => _settingsOpen =
                                                            false,
                                                      );
                                                      p.onChangeModel();
                                                    },
                                              child: Opacity(
                                                opacity: p.working ? 0.5 : 1,
                                                child: Container(
                                                  height: 44,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 16,
                                                      ),
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                    border: Border.all(
                                                      color: const Color(
                                                        0x8034D399,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'Change',
                                                    style: inter(
                                                      14,
                                                      FontWeight.w600,
                                                      C.mint,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        ConfidenceControls(
                                          value: _draftConfidence,
                                          onChanged: (v) => setState(
                                            () => _draftConfidence = v,
                                          ),
                                          disabled: p.working,
                                        ),
                                        const SizedBox(height: 16),
                                        const Divider(height: 1, color: C.titanium),
                                        const SizedBox(height: 16),
                                        Text('ABOUT', style: inter(11, FontWeight.w700, C.mint, letterSpacing: 2)),
                                        const SizedBox(height: 12),
                                        const PrivacyPolicyLink(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ConversationSaveRow(
                                  dirty: _settingsDirty,
                                  theme: const ConversationPanelTheme(
                                    text: C.text,
                                    text2: C.text2,
                                    accent: C.mint,
                                    selectedBg: C.selectedBg,
                                    control: C.carbon,
                                    controlBorder: C.controlBorder,
                                    fontFamily: kFont,
                                  ),
                                  onCancel: () =>
                                      setState(() => _settingsOpen = false),
                                  onSave: _saveSettings,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// While the agent waits for the wake word, the microphone line pulses (a glowing ring) so it is clear the wake word comes first
/// (as the React Native car agent's WakeWordGlow in src/redesign/CarAgentScreen.tsx).
class _WakeWordGlow extends StatefulWidget {
  const _WakeWordGlow({required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  State<_WakeWordGlow> createState() => _WakeWordGlowState();
}

class _WakeWordGlowState extends State<_WakeWordGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_WakeWordGlow old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _sync();
  }

  void _sync() {
    if (widget.on) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) return widget.child;
    return AnimatedBuilder(
      animation: _pulse,
      child: widget.child,
      builder: (context, child) => Stack(
        clipBehavior: Clip.none,
        children: [
          // behind the line: Flutter draws a shadow under the whole box, so the opaque line must cover its inside
          Positioned(
            left: -3,
            top: -3,
            right: -3,
            bottom: -3,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.35 + 0.65 * Curves.easeInOut.transform(_pulse.value),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(31),
                    border: Border.all(color: C.mintLight, width: 2),
                    boxShadow: [
                      BoxShadow(color: C.mint.withValues(alpha: 0.9), blurRadius: 10),
                      BoxShadow(color: C.mint.withValues(alpha: 0.7), blurRadius: 26),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child!,
        ],
      ),
    );
  }
}

/// The microphone hint, with the quoted wake phrase in bold accent color.
class _HintText extends StatelessWidget {
  const _HintText({required this.text, required this.wakePhrase});
  final String text;
  final String wakePhrase;
  @override
  Widget build(BuildContext context) {
    final style = inter(15, FontWeight.w500, C.tag);
    final quoted = '“$wakePhrase”';
    final at = text.indexOf(quoted);
    return Text.rich(
      at < 0
          ? TextSpan(text: text)
          : TextSpan(
              children: [
                TextSpan(text: text.substring(0, at)),
                TextSpan(text: quoted, style: inter(15, FontWeight.w700, C.mintLight)),
                TextSpan(text: text.substring(at + quoted.length)),
              ],
            ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// "set_window(window: driver, position: open)": the tool call of an action, as the card shows it (React Native: callText).
String _callText(CarAction a) =>
    '${a.tool}(${a.args.entries.map((e) => '${e.key}: ${e.value is String ? e.value : jsonEncode(e.value)}').join(', ')})';

/// The agent badge in the header: five voice bars (React Native: the Purple Blue header badge's SVG).
class _VoiceBarsPainter extends CustomPainter {
  const _VoiceBarsPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDCE6FF)
      ..strokeWidth = 2.2 * 16 / 24
      ..strokeCap = StrokeCap.round;
    // the 24x24 icon drawn 16 px wide in the middle of the badge
    final k = 16 / 24;
    final o = Offset((size.width - 16) / 2, (size.height - 16) / 2);
    for (final (x, y1, y2) in const [(4.0, 10.0, 14.0), (8.0, 7.0, 17.0), (12.0, 4.0, 20.0), (16.0, 7.0, 17.0), (20.0, 10.0, 14.0)]) {
      canvas.drawLine(o + Offset(x * k, y1 * k), o + Offset(x * k, y2 * k), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
