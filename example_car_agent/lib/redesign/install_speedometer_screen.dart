// Screen 2 · Install, a speedometer (React Native: src/redesign/InstallSpeedometerScreen.tsx; the Purple Blue skin:
// InstallPurpleBlue.tsx). Dial 0 -> 100 over a 270° sweep from 135°; needle angle = 135 + 2.7 × pct, animated on every progress
// update; three steps below; cancel / retry / continue.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'purple_blue_kit.dart';
import 'theme.dart';

// The Purple Blue designer's colors (React Native: InstallPurpleBlue.tsx).
const _accent = Color(0xFF6E8EF5);
const _accentLight = Color(0xFFA1B9E9);
const _text = Color(0xFFF9FAFB);
const _muted = Color(0xFFA3ADC6);
const _line = Color(0xFF3A4460);

// Dial geometry, in the design's 340 × 320 viewBox.
const _vbW = 340.0;
const _vbH = 320.0;
const _cx = 170.0;
const _cy = 170.0;
const _r = 128.0;
const _start = 135.0;
const _sweep = 270.0;
double _angle(double value) => _start + _sweep * value / 100;
Offset _point(double deg, double r) {
  final a = deg * math.pi / 180;
  return Offset(_cx + r * math.cos(a), _cy + r * math.sin(a));
}

enum _StageState { todo, active, done, failed }

class InstallSpeedometerScreen extends StatelessWidget {
  const InstallSpeedometerScreen({
    super.key,
    required this.name,
    required this.code,
    required this.sizeMB,
    required this.pct,
    required this.mbDone,
    required this.mbTotal,
    required this.stage,
    required this.installed,
    required this.error,
    required this.onCancel,
    required this.onRetry,
    required this.onContinue,
  });
  final String name;
  final String code;
  final int sizeMB;
  final int pct;
  final int mbDone;
  final int mbTotal;

  /// 'download' | 'verify' | null (not started)
  final String? stage;
  final bool installed;
  final String? error;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final value = pct.clamp(0, 100).toDouble();
    final downloadState = installed || stage == 'verify'
        ? _StageState.done
        : error != null
        ? _StageState.failed
        : _StageState.active;
    final verifyState = installed
        ? _StageState.done
        : stage == 'verify'
        ? (error != null ? _StageState.failed : _StageState.active)
        : _StageState.todo;
    final stages = [
      (
        'Downloading',
        stage != null
            ? '$mbDone / $mbTotal MB'
            : (error != null ? '' : 'starting…'),
        downloadState,
      ),
      (
        'Checking the download',
        verifyState == _StageState.active ? 'verifying…' : '',
        verifyState,
      ),
      (
        'Installed on the engine',
        installed ? 'ready' : '',
        installed ? _StageState.done : _StageState.todo,
      ),
    ];
    final d = designScale(context);
    final top = MediaQuery.paddingOf(context).top + d(34);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final dialW = d(_vbW);
    final k = dialW / _vbW;
    return PbScreen(
      margin: false,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(d(24), top, d(24), 0),
                  child: Column(
                    children: [
                      Text(
                        installed ? 'INSTALLED' : 'INSTALLING LANGUAGE PACK',
                        textAlign: TextAlign.center,
                        style: inter(
                          d(11),
                          FontWeight.w700,
                          _accentLight,
                          letterSpacing: d(11) * 0.22,
                        ),
                      ),
                      SizedBox(height: d(6)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          maxLines: 1,
                          style: inter(
                            d(24),
                            FontWeight.w800,
                            _text,
                            letterSpacing: d(24) * 0.02,
                          ),
                        ),
                      ),
                      SizedBox(height: d(6)),
                      Text(
                        '$code voice pack · $sizeMB MB',
                        textAlign: TextAlign.center,
                        style: inter(d(13), FontWeight.w400, _muted),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: d(26)),
                Semantics(
                  label: '${value.round()} percent installed',
                  child: SizedBox(
                    width: dialW,
                    height: _vbH * k,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: value),
                      duration: const Duration(milliseconds: 350),
                      curve: const Cubic(0.3, 1.25, 0.5, 1),
                      builder: (context, v, _) => Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _DialPainter(value: value, needle: v),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: d(216),
                            child: Column(
                              children: [
                                Text(
                                  '${value.round()}',
                                  style:
                                      inter(
                                        d(46),
                                        FontWeight.w800,
                                        _text,
                                        height: d(50),
                                        letterSpacing: -d(46) * 0.02,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        shadows: const [
                                          Shadow(
                                            color: Color(0xB36E8EF5),
                                            blurRadius: 16,
                                          ),
                                        ],
                                      ),
                                ),
                                Text(
                                  'KM/H',
                                  style: inter(
                                    d(12),
                                    FontWeight.w700,
                                    _accentLight,
                                    letterSpacing: d(12) * 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: d(358),
                  margin: EdgeInsets.only(top: d(18)),
                  padding: EdgeInsets.symmetric(
                    horizontal: d(16),
                    vertical: d(4),
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(d(14)),
                    border: Border.all(
                      color: const Color(0x594C6FE0),
                    ), // rgba(76, 111, 224, 0.35)
                    color: const Color(0xE60A0D16), // rgba(10, 13, 22, 0.9)
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < stages.length; i++)
                        Container(
                          height: d(46),
                          decoration: i < stages.length - 1
                              ? const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Color(0xFF1E2433),
                                    ),
                                  ),
                                )
                              : null,
                          child: Row(
                            children: [
                              _StageDot(stages[i].$3, size: d(22)),
                              SizedBox(width: d(12)),
                              Expanded(
                                child: Text(
                                  stages[i].$1,
                                  style: inter(
                                    d(14),
                                    FontWeight.w500,
                                    stages[i].$3 == _StageState.todo
                                        ? _muted
                                        : _text,
                                  ),
                                ),
                              ),
                              SizedBox(width: d(12)),
                              Text(
                                stages[i].$2,
                                style: inter(d(12), FontWeight.w400, _muted)
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(d(20), d(10), d(20), 0),
                    child: Text(
                      error!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: inter(d(13), FontWeight.w500, C.warning2),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: d(16),
            right: d(16),
            bottom: d(24) + bottom,
            child: installed
                ? _PrimaryWide(
                    label: 'Ready to drive — choose a voice',
                    arrow: true,
                    onTap: onContinue,
                  )
                : error != null
                ? Row(
                    children: [
                      Expanded(
                        child: _SecondaryWide(label: 'Cancel', onTap: onCancel),
                      ),
                      SizedBox(width: d(12)),
                      Expanded(
                        child: _PrimaryWide(label: 'Retry', onTap: onRetry),
                      ),
                    ],
                  )
                : _SecondaryWide(label: 'Cancel installation', onTap: onCancel),
          ),
        ],
      ),
    );
  }
}

class _StageDot extends StatelessWidget {
  const _StageDot(this.state, {required this.size});
  final _StageState state;
  final double size;
  @override
  Widget build(BuildContext context) {
    final border = switch (state) {
      _StageState.done || _StageState.active => _accent,
      _StageState.failed => C.warning,
      _StageState.todo => _line,
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
        // the card's color inside the ring: a Flutter shadow is drawn under the whole circle, a CSS one only outside
        color: state == _StageState.done ? _accent : const Color(0xFF0B0E16),
        boxShadow: switch (state) {
          _StageState.active => const [
            BoxShadow(color: Color(0xCC6E8EF5), blurRadius: 8),
          ],
          _StageState.failed => const [
            BoxShadow(color: Color(0xB3F59E0B), blurRadius: 8),
          ],
          _ => null,
        },
      ),
      child: state == _StageState.done
          ? PbSvg.icon(
              'm5 12 5 5 9-10',
              size: size * 12 / 22,
              color: Colors.white,
              strokeWidth: 3.5,
            )
          : null,
    );
  }
}

class _PrimaryWide extends StatelessWidget {
  const _PrimaryWide({
    required this.label,
    required this.onTap,
    this.arrow = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool arrow;
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: d(58),
          padding: EdgeInsets.symmetric(horizontal: d(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(d(14)),
            gradient: kPrimaryGradient,
            boxShadow: [
              BoxShadow(
                color: const Color(0x994C6FE0),
                blurRadius: d(22),
              ), // rgba(76, 111, 224, 0.6)
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(
                    d(16),
                    FontWeight.w800,
                    Colors.white,
                    letterSpacing: arrow ? d(16) * 0.02 : null,
                  ),
                ),
              ),
              if (arrow) ...[
                SizedBox(width: d(10)),
                PbSvg.icon(
                  'M5 12h14M13 6l6 6-6 6',
                  size: d(20),
                  color: Colors.white,
                  strokeWidth: 2.4,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryWide extends StatelessWidget {
  const _SecondaryWide({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: d(58),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(d(14)),
            border: Border.all(color: _line),
            color: const Color(0xEB141A18), // rgba(20, 26, 24, 0.92)
          ),
          child: Text(label, style: inter(d(16), FontWeight.w600, _text)),
        ),
      ),
    );
  }
}

/// The dial, in the design's 340 × 320 viewBox scaled to the widget: rings, the arc up to [value], ticks, numbers, the needle
/// at [needle] (animated) and the hub.
class _DialPainter extends CustomPainter {
  _DialPainter({required this.value, required this.needle});
  final double value;
  final double needle;

  static final _needleGlow = parseSvgPath(
    'M170 164 L284 168.5 L284 171.5 L170 176 Z',
  );
  static final _needle = parseSvgPath('M170 166 L284 169 L284 171 L170 174 Z');
  static final _needleTail = parseSvgPath(
    'M170 167 L146 169 L146 171 L170 173 Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / _vbW;
    canvas.save();
    canvas.scale(k);
    const c = Offset(_cx, _cy);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawCircle(
      c,
      152,
      Paint()..color = const Color(0xD90A0E1C),
    ); // rgba(10, 14, 28, 0.85)
    canvas.drawCircle(c, 152, stroke(_line, 3));
    canvas.drawCircle(c, 146, stroke(const Color(0xFF2A3142), 1));
    void arc(double from, double to, Color color, double width) {
      if (to - from < 0.5) to = from + 0.5;
      final start = _angle(from) * math.pi / 180;
      final sweep = (to - from) * _sweep / 100 * math.pi / 180;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: _r),
        start,
        sweep,
        false,
        stroke(color, width)..strokeCap = StrokeCap.round,
      );
    }

    arc(0, 100, const Color(0xFF1B2131), 12);
    arc(
      0,
      math.max(value, 0.5),
      const Color(0x596E8EF5),
      20,
    ); // rgba(110, 142, 245, 0.35)
    arc(0, math.max(value, 0.5), _accent, 12);
    for (var i = 0; i <= 100; i += 5) {
      final major = i % 10 == 0;
      canvas.drawLine(
        _point(_angle(i.toDouble()), major ? 104 : 110),
        _point(_angle(i.toDouble()), 116),
        stroke(i <= value ? _accentLight : _line, major ? 3 : 1.5)
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i <= 100; i += 10) {
      final p = _point(_angle(i.toDouble()), 88);
      final tp = TextPainter(
        text: TextSpan(
          text: '$i',
          style: inter(
            13,
            FontWeight.w700,
            i <= value ? _text : const Color(0xFF5F6A85),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy - tp.height / 2));
    }
    // the needle, drawn pointing right and turned around the hub
    canvas.save();
    canvas.translate(_cx, _cy);
    canvas.rotate(_angle(needle) * math.pi / 180);
    canvas.translate(-_cx, -_cy);
    canvas.drawPath(
      _needleGlow,
      Paint()..color = const Color(0x736E8EF5),
    ); // rgba(110, 142, 245, 0.45)
    canvas.drawPath(_needle, Paint()..color = _text);
    canvas.drawPath(_needleTail, Paint()..color = const Color(0xFF4A5470));
    canvas.restore();
    canvas.drawCircle(c, 16, Paint()..color = const Color(0xFF1E2433));
    canvas.drawCircle(c, 16, stroke(const Color(0xFF4A5470), 2));
    canvas.drawCircle(c, 8, Paint()..color = const Color(0x596E8EF5));
    canvas.drawCircle(c, 5, Paint()..color = _accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.value != value || old.needle != needle;
}
