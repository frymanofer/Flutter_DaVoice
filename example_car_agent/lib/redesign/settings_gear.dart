// The settings gear on every setup screen (language, voice, speaker, wake word...), as the React Native car agent's
// src/redesign/SettingsGear.tsx: it floats at the top right and opens the conversation settings (turns or interrupt, wake word or just
// talk, the timeouts and pre-fetch) and the privacy policy. Nothing changes until Save. The car screen has its own gear in its top bar,
// with the model settings as well.
import 'package:flutter/material.dart';

import '../conversation/conversation_settings.dart';
import '../conversation/conversation_settings_panel.dart';
import 'privacy_policy_link.dart';
import 'theme.dart';

const _panelTheme = ConversationPanelTheme(
  text: C.text,
  text2: C.text2,
  accent: C.mint,
  selectedBg: Color(0xFF1C4636),
  control: C.carbon,
  controlBorder: C.controlBorder,
  fontFamily: kFont,
);

/// [child] with the gear on top of it.
class WithSettingsGear extends StatelessWidget {
  const WithSettingsGear({super.key, required this.value, required this.onChanged, required this.wakePhrase, required this.child});

  final ConversationSettings value;
  final ValueChanged<ConversationSettings> onChanged;
  final String wakePhrase;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: top + 10,
          right: 14,
          child: Semantics(
            button: true,
            label: 'Settings: conversation mode',
            child: GestureDetector(
              key: const ValueKey('setup:settings'),
              onTap: () => showDialog<void>(
                context: context,
                barrierColor: const Color(0x99000000),
                builder: (_) => _SettingsSheet(value: value, onChanged: onChanged, wakePhrase: wakePhrase),
              ),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0x66000000),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x38FFFFFF)),
                ),
                child: const Icon(Icons.settings_rounded, color: C.text, size: 22),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.value, required this.onChanged, required this.wakePhrase});

  final ConversationSettings value;
  final ValueChanged<ConversationSettings> onChanged;
  final String wakePhrase;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  // a draft: nothing changes in the app until Save
  late ConversationSettings _draft = widget.value;

  @override
  Widget build(BuildContext context) {
    final title = inter(11, FontWeight.w700, C.mint, letterSpacing: 2);
    return Dialog(
      backgroundColor: const Color(0xFF0E1513),
      insetPadding: const EdgeInsets.fromLTRB(14, 64, 14, 24),
      alignment: Alignment.topCenter,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.tileBorder)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('CONVERSATION', style: title),
                    const SizedBox(height: 12),
                    ConversationSettingsPanel(
                      value: _draft,
                      onChanged: (v) => setState(() => _draft = v),
                      wakePhrase: widget.wakePhrase,
                      theme: _panelTheme,
                    ),
                    const SizedBox(height: 10),
                    Text('The model and local confidence settings are on the car screen (the gear at its top).',
                        style: inter(12, FontWeight.w400, C.text2, height: 17)),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: C.titanium),
                    const SizedBox(height: 14),
                    Text('ABOUT', style: title),
                    const SizedBox(height: 10),
                    const PrivacyPolicyLink(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ConversationSaveRow(
              dirty: _draft != widget.value,
              theme: _panelTheme,
              onCancel: () => Navigator.of(context).pop(),
              onSave: () {
                widget.onChanged(_draft);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
