// Screen 6 · Wake word, "Purple Blue" (React Native: src/redesign/WakeWordPurpleBlue.tsx, from the designer's Skin Puple Blue
// WakeWord.dc.html / screens/06_WakeWord.png): the blue emblem with pulsing rings, the wake phrase, chips for voice / language /
// speaker check; or the speech-session card while a session runs. Values in pt on the 390 pt wide design, scaled with the screen
// width (d).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

const _kEmblemBlue = 'assets/images/redesign/DaVoice_emblem_blue.png';

// The designer's colors (WakeWordPurpleBlue.tsx).
const _button = Color(0xFF1A1F2B);
const _buttonText = Color(0xFFD1D5DB);

/// A CSS blur radius (React Native boxShadow) as a Flutter BoxShadow blurRadius (CSS: sigma = blur / 2).
double _blur(double css) => math.max(0, (css / 2 - 0.5) / 0.57735);

class WakeSession {
  const WakeSession({
    required this.title,
    required this.rows,
    this.onContinue,
    this.onBack,
  });
  final String title;
  final List<(String, String)> rows;
  final VoidCallback? onContinue;
  final VoidCallback? onBack;
}

const _bars = [
  4,
  12,
  6,
  20,
  8,
  28,
  14,
  34,
  20,
  38,
  26,
  38,
  20,
  34,
  14,
  28,
  8,
  20,
  6,
  12,
  4,
];

class WakeWordScreen extends StatefulWidget {
  const WakeWordScreen({
    super.key,
    required this.wakePhrase,
    required this.message,
    required this.listening,
    required this.heard,
    required this.voice,
    required this.language,
    required this.driverOnly,
    this.onSimulateWakeWord,
    this.session,
  });
  final String wakePhrase;

  /// The app's status line (preparing, initializing, say the wake word…).
  final String message;
  final bool listening;

  /// Briefly true when the wake word was heard.
  final bool heard;
  final String voice;
  final String language;
  final bool driverOnly;
  /// Starts the conversation as if the wake word was heard: a button for whoever can't or won't say it (shown only while listening).
  final VoidCallback? onSimulateWakeWord;
  final WakeSession? session;
  @override
  State<WakeWordScreen> createState() => _WakeWordScreenState();
}

class _WakeWordScreenState extends State<WakeWordScreen>
    with TickerProviderStateMixin {
  late final AnimationController _rings = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4000),
  );
  late final AnimationController _barsPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(WakeWordScreen old) {
    super.didUpdateWidget(old);
    if (old.listening != widget.listening) _sync();
  }

  void _sync() {
    if (widget.listening) {
      _rings.repeat();
      _barsPulse.repeat(reverse: true);
    } else {
      _rings.stop();
      _rings.value = 0;
      _barsPulse.stop();
    }
  }

  @override
  void dispose() {
    _rings.dispose();
    _barsPulse.dispose();
    super.dispose();
  }

  Widget _ring(double delay, double size) => AnimatedBuilder(
    animation: _rings,
    builder: (context, _) {
      // three rings, 800 ms apart, each expanding for 2.4 s of a 4 s cycle
      final t = ((_rings.value * 4000 - delay) / 2400);
      final on = widget.listening && t >= 0 && t <= 1;
      final v = Curves.easeOut.transform(t.clamp(0.0, 1.0));
      return Opacity(
        opacity: on ? 0.9 * (1 - v) : 0,
        child: Transform.scale(
          scale: 0.75 + 0.7 * v,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tint(0.7), width: 2),
            ),
          ),
        ),
      );
    },
  );

  Widget _chip(String text, double Function(double) d, {bool on = false}) => Container(
    height: d(32),
    padding: EdgeInsets.symmetric(horizontal: d(12)),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(d(16)),
      border: Border.all(color: on ? tint(0.5) : C.border),
      color: on ? const Color(0x1F4C6FE0) : const Color(0xFF171C29),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(text, maxLines: 1, style: inter(d(12), FontWeight.w400, on ? C.mint : _buttonText)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final sb = media.padding.top;
    final width = media.size.width;
    double d(double v) => v * width / kDesignWidth;
    final p = widget;
    final box = d(340);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: C.bg,
        child: Container(
          // radial-gradient(circle at 50% 40%, #161D33 0%, #0C0F14 60%): the circle reaches the farthest corner
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.39,
              colors: [Color(0xFF161D33), C.bg],
              stops: [0, 0.6],
            ),
          ),
          child: Stack(
            children: [
              // faint 45° lines
              const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _LinesPainter()))),
              Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(d(16), sb + d(16), d(16), 0),
                    child: SizedBox(
                      height: 44,
                      child: Center(
                        child: Text(
                          'STEP 4 OF 5',
                          style: inter(
                            d(11),
                            FontWeight.w700,
                            C.mint,
                            letterSpacing: d(11) * 0.18,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (p.session != null)
                    Container(
                      margin: EdgeInsets.fromLTRB(d(16), d(40), d(16), 0),
                      padding: EdgeInsets.all(d(18)),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(d(16)),
                        border: Border.all(color: C.controlBorder, width: 1.5),
                        color: C.messageCard,
                        boxShadow: kLift,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            p.session!.title,
                            textAlign: TextAlign.center,
                            style: inter(d(22), FontWeight.w700, C.text),
                          ),
                          for (final (label, value) in p.session!.rows) ...[
                            SizedBox(height: d(14)),
                            Text(
                              label.toUpperCase(),
                              style: inter(
                                d(11),
                                FontWeight.w600,
                                C.text2,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              value,
                              style: inter(
                                d(15),
                                FontWeight.w500,
                                C.text,
                                height: d(21),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else ...[
                    SizedBox(height: d(24)),
                    SizedBox(
                      width: box,
                      height: box,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          _ring(0, box - d(80)),
                          _ring(800, box - d(80)),
                          _ring(1600, box - d(80)),
                          Container(
                            width: box - d(40),
                            height: box - d(40),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: C.tileBorder),
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: d(250),
                            height: d(250),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: p.heard ? C.mint : tint(0.55),
                                  blurRadius: _blur(p.heard ? 60 : 30),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              _kEmblemBlue,
                              width: d(250),
                              height: d(250),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: d(6)),
                    FadeTransition(
                      opacity: p.listening
                          ? Tween(begin: 0.55, end: 1.0).animate(
                              CurvedAnimation(
                                parent: _barsPulse,
                                curve: Curves.easeInOut,
                              ),
                            )
                          : const AlwaysStoppedAnimation(0.25),
                      child: CustomPaint(
                        size: Size(d(260), d(44)),
                        painter: const _BarsPainter(),
                      ),
                    ),
                    SizedBox(height: d(22)),
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: d(28)),
                        child: Column(
                          children: p.listening
                              ? [
                                  Text(
                                    'Listening for the wake word',
                                    textAlign: TextAlign.center,
                                    style: inter(d(15), FontWeight.w400, C.text2),
                                  ),
                                  SizedBox(height: d(8)),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '“${p.wakePhrase}”',
                                      maxLines: 1,
                                      style:
                                          inter(
                                            d(34),
                                            FontWeight.w800,
                                            C.text,
                                            height: d(38),
                                            letterSpacing: -0.5,
                                          ).copyWith(
                                            shadows: [
                                              Shadow(
                                                color: tint(0.45),
                                                blurRadius: 18,
                                              ),
                                            ],
                                          ),
                                    ),
                                  ),
                                  SizedBox(height: d(8)),
                                  Text(
                                    'then say what you want the car to do',
                                    textAlign: TextAlign.center,
                                    style: inter(d(14), FontWeight.w400, C.text2),
                                  ),
                                ]
                              : [
                                  Text(
                                    p.message,
                                    textAlign: TextAlign.center,
                                    style: inter(
                                      d(22),
                                      FontWeight.w700,
                                      Colors.white,
                                      height: d(28),
                                    ),
                                  ),
                                ],
                        ),
                      ),
                    ),
                    SizedBox(height: d(24)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: d(12)),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: d(8),
                        runSpacing: d(8),
                        children: [
                          if (p.voice.isNotEmpty) _chip('Voice · ${p.voice}', d),
                          if (p.language.isNotEmpty) _chip(p.language, d),
                          _chip(p.driverOnly ? 'Driver only' : 'Anyone', d, on: p.driverOnly),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              Positioned(
                left: d(16),
                right: d(16),
                bottom: d(24) + media.padding.bottom,
                child: Row(
                  children: [
                    if (p.session?.onBack != null)
                      Expanded(
                        child: _Button(
                          label: 'Back',
                          onPressed: p.session!.onBack!,
                          d: d,
                        ),
                      ),
                    if (p.session?.onBack != null &&
                        p.session?.onContinue != null)
                      SizedBox(width: d(10)),
                    if (p.session?.onContinue != null)
                      Expanded(
                        flex: 2,
                        child: _Button(
                          label: 'Continue',
                          onPressed: p.session!.onContinue!,
                          d: d,
                        ),
                      ),
                    if (p.session == null &&
                        p.listening &&
                        p.onSimulateWakeWord != null)
                      Expanded(
                        child: _Button(
                          label: 'Start without the wake word',
                          onPressed: p.onSimulateWakeWord!,
                          d: d,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The screen's quiet button (WakeWordPurpleBlue.tsx Button).
class _Button extends StatelessWidget {
  const _Button({required this.label, required this.onPressed, required this.d});
  final String label;
  final VoidCallback onPressed;
  final double Function(double) d;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onPressed,
      child: Container(
        height: d(58),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: d(12)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(d(14)),
          color: _button,
          border: Border.all(color: C.tileBorder),
        ),
        child: Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: inter(d(15), FontWeight.w600, _buttonText),
        ),
      ),
    ),
  );
}

/// Faint 45° lines, 3 pt wide every 7 pt (rgba(255, 255, 255, 0.018)).
class _LinesPainter extends CustomPainter {
  const _LinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stripe = Paint()
      ..color = const Color(0x05FFFFFF)
      ..strokeWidth = 3;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final end = size.width + size.height;
    for (double x = -size.height; x < end; x += 7 * math.sqrt2) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), stripe);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinesPainter old) => false;
}

/// The voice bars (260 x 44 viewBox), scaled to the paint size.
class _BarsPainter extends CustomPainter {
  const _BarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 260, size.height / 44);
    final paint = Paint()
      ..color = C.mint.withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _bars.length; i++) {
      final h = _bars[i].toDouble();
      final x = 10.0 + i * 12;
      canvas.drawLine(Offset(x, 22 - h / 2), Offset(x, 22 + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => false;
}
