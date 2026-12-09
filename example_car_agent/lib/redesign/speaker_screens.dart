// Screens 4 and 5 · Speaker isolation (React Native: src/redesign/SpeakerScreen.tsx, SignatureScreen.tsx, VoiceTestScreen.tsx;
// the Purple Blue skin: SpeakerPurpleBlue.tsx, SignaturePurpleBlue.tsx): isolate your voice? -> read five sentences aloud (the
// voice signature) -> test your voice.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'chrome.dart';
import 'purple_blue_kit.dart';
import 'theme.dart';

// The Purple Blue designer's colors (React Native: SpeakerPurpleBlue.tsx, SignaturePurpleBlue.tsx).
const _eyebrow = Color(0xFF6E8EF5);
const _title = Color(0xFFF9FAFB);
const _body = Color(0xFFA3ADC6);
const _subtitle = Color(0xFFC7D0E6);
const _notice = Color(0xFFFBBF24);
const _line = Color(0xFF3A4460);
const _lineDot = Color(0xFF111520);
const _outlineText = Color(0xFFAFC1FF);

// SVG paths of the design's icons (24 × 24).
const _shieldCheck =
    'M12 3 5 6v5c0 4.5 3 8.2 7 10 4-1.8 7-5.5 7-10V6zM9 12l2 2 4-4';
const _shieldBars =
    'M12 3 5 6v5c0 4.5 3 8.2 7 10 4-1.8 7-5.5 7-10V6zM9 11v2M12 9v6M15 10.5v3';
const _chevron = 'm9 6 6 6-6 6';
const _redo = 'M3 12a9 9 0 1 0 3-6.7M3 4v4h4';

/// Step 3: isolate the driver's voice (create / use the saved voice signature) or answer any voice.
/// The Purple Blue design (React Native: SpeakerPurpleBlue.tsx); while [busy] the buttons are disabled.
class SpeakerScreen extends StatelessWidget {
  const SpeakerScreen({
    super.key,
    required this.hasSaved,
    required this.busy,
    required this.onUseSaved,
    required this.onCreate,
    required this.onSkip,
    this.notice = '',
  });
  final bool hasSaved;
  final bool busy;
  final VoidCallback onUseSaved;
  final VoidCallback onCreate;
  final VoidCallback onSkip;

  /// Shown above the buttons after a recording failed (svEnrollmentFailedNotice).
  final String notice;

  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    VoidCallback? enabled(VoidCallback f) => busy ? null : f;
    return PbScreen(
      child: Stack(
        children: [
          // the circuit traces in the top corners
          Positioned(
            right: d(8),
            top: d(10),
            child: PbSvg(
              size: Size(d(90), d(70)),
              viewBox: const Size(90, 70),
              shapes: [
                for (final p in const [
                  'M2 6H58L72 20V66',
                  'M24 14H52L62 24V50',
                ])
                  PbShape.path(
                    p,
                    stroke: _line,
                    strokeWidth: 1.2,
                    round: false,
                  ),
                for (final c in const [
                  (2.0, 6.0),
                  (24.0, 14.0),
                  (72.0, 66.0),
                  (62.0, 50.0),
                ])
                  PbShape.circle(
                    c.$1,
                    c.$2,
                    2.5,
                    fill: _lineDot,
                    stroke: _line,
                    strokeWidth: 1.2,
                  ),
              ],
            ),
          ),
          Positioned(
            left: d(8),
            top: d(10),
            child: PbSvg(
              size: Size.square(d(70)),
              viewBox: const Size.square(70),
              shapes: [
                PbShape.path(
                  'M68 6H22L8 20V60',
                  stroke: _line,
                  strokeWidth: 1.2,
                  round: false,
                ),
                for (final c in const [(68.0, 6.0), (8.0, 60.0)])
                  PbShape.circle(
                    c.$1,
                    c.$2,
                    2.5,
                    fill: _lineDot,
                    stroke: _line,
                    strokeWidth: 1.2,
                  ),
              ],
            ),
          ),
          CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(d(24), d(28), d(24), d(24)),
                      child: Column(
                        children: [
                          Text(
                            'STEP 3 OF 5',
                            textAlign: TextAlign.center,
                            style: inter(
                              d(11),
                              FontWeight.w700,
                              _eyebrow,
                              letterSpacing: d(11) * 0.18,
                            ),
                          ),
                          SizedBox(height: d(8)),
                          Text(
                            skinTitle('Isolate your voice?'),
                            textAlign: TextAlign.center,
                            style: inter(
                              d(24),
                              FontWeight.w700,
                              _title,
                              height: d(24) * 1.2,
                              letterSpacing: d(24) * 0.04,
                            ),
                          ),
                          SizedBox(height: d(8)),
                          Text(
                            '(No interruption from other speakers)',
                            textAlign: TextAlign.center,
                            style: inter(
                              d(13),
                              FontWeight.w500,
                              _subtitle,
                              height: d(13) * 1.35,
                            ),
                          ),
                          SizedBox(height: d(8) + d(6)),
                          Text(
                            'A voice signature lets the agent ignore passengers and the radio. It never leaves this phone.',
                            textAlign: TextAlign.center,
                            style: inter(
                              d(14),
                              FontWeight.w400,
                              _body,
                              height: d(14) * 1.35,
                            ),
                          ),
                          if (notice.isNotEmpty) ...[
                            SizedBox(height: d(8) + d(4)),
                            Text(
                              notice,
                              textAlign: TextAlign.center,
                              style: inter(d(13), FontWeight.w500, _notice),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // The choice is a call to action: a filled, glowing button with an arrow; "Record it again" is an
                    // outlined button.
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: d(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: hasSaved
                            ? [
                                _CallToAction(
                                  semanticsLabel:
                                      'Use my saved voice signature',
                                  minHeight: d(72),
                                  icon: _shieldCheck,
                                  title: 'Use my saved signature',
                                  subtitle: 'Recorded on this phone',
                                  onTap: enabled(onUseSaved),
                                ),
                                SizedBox(height: d(14)),
                                _OutlineButton(
                                  label: 'Record it again',
                                  onTap: enabled(onCreate),
                                ),
                              ]
                            : [
                                _CallToAction(
                                  semanticsLabel: 'Create my voice signature',
                                  minHeight: d(76),
                                  icon: _shieldBars,
                                  title: 'Create my voice signature',
                                  subtitle:
                                      '5 short samples · about 15 seconds',
                                  badge: 'Recommended',
                                  onTap: enabled(onCreate),
                                ),
                              ],
                      ),
                    ),
                    const Spacer(),
                    // Skipping is the quiet choice: a text button, not a third box.
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        d(16),
                        d(16),
                        d(16),
                        d(20) + bottom,
                      ),
                      child: _Pressable(
                        semanticsLabel: 'Skip',
                        onTap: enabled(onSkip),
                        child: Container(
                          constraints: BoxConstraints(minHeight: d(52)),
                          alignment: Alignment.center,
                          child: Text(
                            'Skip — answer anyone',
                            textAlign: TextAlign.center,
                            style: inter(d(15), FontWeight.w600, _body)
                                .copyWith(
                                  decoration: TextDecoration.underline,
                                  decorationColor: _body,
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
    );
  }
}

/// A button: [semanticsLabel] for screen readers, half transparent and not tappable while [onTap] is null.
class _Pressable extends StatelessWidget {
  const _Pressable({
    required this.semanticsLabel,
    required this.onTap,
    required this.child,
  });
  final String semanticsLabel;
  final VoidCallback? onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: semanticsLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(opacity: onTap == null ? 0.5 : 1, child: child),
    ),
  );
}

/// The call to action: the same filled blue as the Continue buttons of the other screens, an icon, two lines and a chevron.
class _CallToAction extends StatelessWidget {
  const _CallToAction({
    required this.semanticsLabel,
    required this.minHeight,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
  final String semanticsLabel;
  final double minHeight;
  final String icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    final gap = badge == null ? d(3) : d(4);
    return _Pressable(
      semanticsLabel: semanticsLabel,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: EdgeInsets.fromLTRB(d(18), d(12), d(14), d(12)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(d(16)),
          border: Border.all(
            color: const Color(0x8CAFC1FF),
          ), // rgba(175, 193, 255, 0.55)
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4B6AD6), Color(0xFF344FAA)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x8C344FAA),
              offset: Offset(0, d(8)),
              blurRadius: d(24),
            ),
            BoxShadow(color: const Color(0x596E8EF5), blurRadius: d(18)),
          ],
        ),
        child: Row(
          children: [
            PbSvg.icon(
              icon,
              size: d(26),
              color: Colors.white,
              strokeWidth: 1.9,
            ),
            SizedBox(width: d(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: inter(d(17), FontWeight.w700, Colors.white),
                  ),
                  SizedBox(height: gap),
                  Text(
                    subtitle,
                    style: inter(
                      d(13),
                      FontWeight.w400,
                      const Color(0xD1FFFFFF),
                    ),
                  ),
                  if (badge != null) ...[
                    SizedBox(height: gap + d(2)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: d(3),
                        horizontal: d(8),
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(d(8)),
                        color: const Color(
                          0x2EFFFFFF,
                        ), // rgba(255, 255, 255, 0.18)
                      ),
                      child: Text(
                        badge!,
                        style: inter(d(11), FontWeight.w700, Colors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: d(14)),
            PbSvg.icon(
              _chevron,
              size: d(22),
              color: Colors.white,
              strokeWidth: 2.4,
            ),
          ],
        ),
      ),
    );
  }
}

/// The outlined button ("Record it again").
class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    return _Pressable(
      semanticsLabel: label,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: d(56)),
        padding: EdgeInsets.symmetric(horizontal: d(16)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(d(16)),
          border: Border.all(color: const Color(0xFF6E8EF5), width: 1.5),
          color: const Color(0x146E8EF5), // rgba(110, 142, 245, 0.08)
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PbSvg.icon(_redo, size: d(20), color: _outlineText),
            SizedBox(width: d(10)),
            Flexible(
              child: Text(
                label,
                style: inter(d(16), FontWeight.w600, _outlineText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 3 · voice signature: one sentence per sample, a progress ring and five segment dots.
/// The Purple Blue design (React Native: SignaturePurpleBlue.tsx).
class SignatureScreen extends StatefulWidget {
  const SignatureScreen({
    super.key,
    required this.collected,
    required this.target,
    required this.sentences,
  });
  final int collected;
  final int target;
  final List<String> sentences;
  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends State<SignatureScreen> {
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    final total = math.max(1, widget.target);
    final count = widget.collected.clamp(0, total);
    final next = math.min(total, count + 1);
    final sentence = widget.sentences.isEmpty
        ? ''
        : widget.sentences[math.min(count, widget.sentences.length - 1)];
    return PbScreen(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(d(24), d(22), d(24), d(8)),
              child: Column(
                children: [
                  Text(
                    'STEP 3 OF 5 · VOICE SIGNATURE',
                    textAlign: TextAlign.center,
                    style: inter(
                      d(11),
                      FontWeight.w700,
                      _eyebrow,
                      letterSpacing: d(11) * 0.18,
                    ),
                  ),
                  SizedBox(height: d(6)),
                  Text(
                    skinTitle('Capture your voice'),
                    textAlign: TextAlign.center,
                    style: inter(
                      d(24),
                      FontWeight.w700,
                      _title,
                      height: d(24) * 1.2,
                      letterSpacing: d(24) * 0.04,
                    ),
                  ),
                  SizedBox(height: d(6)),
                  Text(
                    'Speak naturally for a couple of seconds each time.',
                    textAlign: TextAlign.center,
                    style: inter(
                      d(14),
                      FontWeight.w400,
                      _body,
                      height: d(14) * 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: d(18), bottom: d(10)),
              child: Center(
                child: Semantics(
                  label: '$count of $total sentences captured',
                  child: SizedBox.square(
                    dimension: d(210),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RingPainter(count / total),
                          ),
                        ),
                        Container(
                          width: d(150),
                          height: d(150),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _line),
                            gradient: const RadialGradient(
                              colors: [
                                Color(0x294C6FE0),
                                Color(0x000D1210),
                              ], // rgba(76, 111, 224, 0.16) -> clear
                              stops: [0, 0.7],
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              PbSvg(
                                size: Size(d(96), d(40)),
                                viewBox: const Size(96, 40),
                                shapes: [
                                  PbShape.path(
                                    'M6 17v6M16 12v16M26 6v28M36 14v12M46 3v34M56 10v20M66 5v30M76 13v14M86 17v6',
                                    stroke: _eyebrow,
                                    strokeWidth: 4,
                                  ),
                                ],
                              ),
                              SizedBox(height: d(8)),
                              Text(
                                'Listening',
                                style: inter(d(13), FontWeight.w600, _eyebrow),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: d(18)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) SizedBox(width: d(10)),
                    Container(
                      width: d(34),
                      height: d(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(d(3)),
                        color: i < count ? _eyebrow : const Color(0xFF262D40),
                        boxShadow: i < count
                            ? const [
                                BoxShadow(
                                  color: Color(0xB36E8EF5),
                                  blurRadius: 6,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              margin: EdgeInsets.symmetric(horizontal: d(16)),
              padding: EdgeInsets.symmetric(vertical: d(14), horizontal: d(16)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(d(14)),
                border: Border.all(
                  color: const Color(0x734C6FE0),
                ), // rgba(76, 111, 224, 0.45)
                color: const Color(0xD91E2332), // rgba(30, 35, 50, 0.85)
              ),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SAMPLE $next OF $total · SAY ANYTHING, FOR EXAMPLE',
                      style: inter(
                        d(12),
                        FontWeight.w600,
                        _body,
                        letterSpacing: d(12) * 0.08,
                      ),
                    ),
                    SizedBox(height: d(6)),
                    // a new sentence fades in, so the change is noticed
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topLeft,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        '“$sentence”',
                        key: ValueKey(count),
                        style: inter(
                          d(17),
                          FontWeight.w600,
                          _title,
                          height: d(17) * 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: d(16)),
          ],
        ),
      ),
    );
  }
}

/// The progress ring (210 × 210 design, radius 92): the track, the accent's glow and the accent, from the top clockwise.
class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction);
  final double fraction;
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 210;
    final c = Offset(size.width / 2, size.height / 2);
    final r = 92 * k;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF1E2433)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10 * k,
    );
    final f = fraction.clamp(0.0, 1.0);
    if (f <= 0) return;
    for (final (color, width) in const [
      (Color(0x4D6E8EF5), 16.0),
      (Color(0xFF6E8EF5), 10.0),
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * f,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * k
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction;
}

/// After the voice signature: the user speaks and sees, live, whether the agent recognises the voice.
class VoiceTestScreen extends StatefulWidget {
  const VoiceTestScreen({
    super.key,
    required this.wakePhrase,
    required this.score,
    required this.isMatch,
    required this.sinceLast,
    required this.canContinue,
    required this.onContinue,
  });
  final String wakePhrase;

  /// The latest verification result; null until the first one arrives.
  final double? score;
  final bool? isMatch;

  /// Time since that result ("1.2s"), or "N/A".
  final String sinceLast;
  final bool canContinue;
  final VoidCallback onContinue;
  @override
  State<VoiceTestScreen> createState() => _VoiceTestScreenState();
}

class _VoiceTestScreenState extends State<VoiceTestScreen> {
  /// How long "It's you" stays after the last matching result, so it can be read between words.
  static const _matchHold = Duration(seconds: 2);
  DateTime _lastMatchAt = DateTime.fromMillisecondsSinceEpoch(0);

  Widget _metric(String label, String value, {Color? tone}) => Expanded(
    child: Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.tileBorder),
        color: C.tile,
        boxShadow: kLift,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label.toUpperCase(),
            style: inter(10, FontWeight.w700, C.tag, letterSpacing: 1),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: inter(20, FontWeight.w800, tone ?? Colors.white),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasResult = widget.score != null && widget.isMatch != null;
    if (widget.isMatch == true) _lastMatchAt = DateTime.now();
    final match =
        hasResult &&
        (widget.isMatch! ||
            DateTime.now().difference(_lastMatchAt) < _matchHold);
    final detail = !match && hasResult ? 'No match' : '';
    return PanelScreen(
      leftTrace: true,
      doubleTrace: true,
      child: Column(
        children: [
          Heading(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
            eyebrow: 'Step 3 of 5 · Voice signature',
            title: 'Test your voice',
            subtitle: 'Say anything. Then let someone else try.',
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              // shrinks on a short screen instead of overflowing
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: match ? C.mintLight : C.olive,
                          width: 2,
                        ),
                        color: match ? C.mint : C.s1,
                        boxShadow: match
                            ? [
                                BoxShadow(
                                  color: primaryTint(0.7),
                                  blurRadius: 28,
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      // React Native: VoiceTestScreen.tsx StatusIcon
                      child: match
                          ? PbSvg.icon(
                              'm5 12 4.5 4.5L19 7',
                              size: 54,
                              color: C.onPrimary,
                              strokeWidth: 2.6,
                            )
                          : PbSvg.icon(
                              'M4 11v2M8 8v8M12 4v16M16 8v8M20 11v2',
                              size: 54,
                              color: C.mint,
                              strokeWidth: 2.4,
                            ),
                    ),
                    Text(
                      match ? "It's you" : 'Listening…',
                      textAlign: TextAlign.center,
                      style: inter(
                        26,
                        FontWeight.w800,
                        match ? C.mintLight : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: inter(14, FontWeight.w500, C.tag, height: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _metric(
                  'Last score',
                  hasResult ? widget.score!.toStringAsFixed(3) : '—',
                ),
                const SizedBox(width: 8),
                _metric(
                  'Match',
                  hasResult ? (widget.isMatch! ? 'Yes' : 'No') : '—',
                  tone: hasResult
                      ? (widget.isMatch! ? C.mintLight : C.warning2)
                      : null,
                ),
                const SizedBox(width: 8),
                _metric(
                  'Since last',
                  widget.sinceLast == 'N/A' ? '—' : widget.sinceLast,
                ),
              ],
            ),
          ),
          Footer(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: widget.canContinue ? 'Continue' : 'Waiting…',
                  onPressed: widget.canContinue ? widget.onContinue : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
