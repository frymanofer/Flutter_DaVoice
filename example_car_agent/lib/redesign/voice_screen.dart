// Screen 3 · Voice, "Purple Blue" (React Native: src/redesign/VoicePurpleBlue.tsx, from the designer's Skin Puple Blue Voice.dc.html /
// screens/03_Voice.png, with the designer's avatars in assets/images/avatars): clone a new voice, the expressive voices with three
// style examples, the built-in voices, the user's cloned voices, and Continue. A voice without an avatar shows its initial. Values in
// pt on the 390 pt wide design, scaled with the screen width (d).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tts/voice_styles.dart';
import 'theme.dart';

class ExpressiveVoice {
  const ExpressiveVoice(this.name, this.styles);
  final String name;
  final int styles;
}

const _avatars = {'Ariana', 'Gloria', 'Hanna', 'Jenny', 'Kate', 'Matthew', 'Rich'};

// The designer's colors (VoicePurpleBlue.tsx).
const _card = Color(0xD91E2332); // rgba(30, 35, 50, 0.85)
const _offBorder = Color(0x594C6FE0); // rgba(76, 111, 224, 0.35)
const _chip = Color(0xFF1A1F2B);

/// A CSS blur radius (React Native boxShadow) as a Flutter BoxShadow blurRadius (CSS: sigma = blur / 2).
double _blur(double css) => math.max(0, (css / 2 - 0.5) / 0.57735);

class VoiceScreen extends StatelessWidget {
  const VoiceScreen({
    super.key,
    required this.expressive,
    required this.originalVoice,
    required this.builtIn,
    required this.cloned,
    required this.selected,
    required this.examples,
    required this.playingExample,
    required this.busy,
    required this.onSelect,
    required this.onPlayExample,
    required this.onClone,
    required this.onDeleteCloned,
    required this.onContinue,
  });

  /// Voices with emotions / styles, and how many styles each has.
  final List<ExpressiveVoice> expressive;

  /// The v1 model's own voice (fastest), shown first among the built-in ones.
  final String? originalVoice;
  final List<String> builtIn;
  final List<String> cloned;
  final String selected;
  final List<VoiceStyleExample> examples;
  final String? playingExample;
  final bool busy;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onPlayExample;
  final VoidCallback onClone;
  final ValueChanged<String> onDeleteCloned;
  final VoidCallback onContinue;

  /// A selectable card / cell / chip: the accent border and a soft glow when selected.
  static BoxDecoration _tile(bool on, double radius) => BoxDecoration(
    color: _card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: on ? C.mint : _offBorder),
    boxShadow: on ? [BoxShadow(color: const Color(0x594C6FE0), blurRadius: _blur(12))] : null,
  );

  static Widget _avatar(String name, bool on, double size) {
    final initial = Container(
      color: C.selectedBg,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: inter(size * 0.4, FontWeight.w700, C.text),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: on ? C.mint : C.border, width: 2),
      ),
      child: ClipOval(
        child: _avatars.contains(name)
            ? Image.asset(
                'assets/images/avatars/$name.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => initial,
              )
            : initial,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = [?originalVoice, ...builtIn];
    final maxStyles = expressive.fold<int>(
      0,
      (m, v) => v.styles > m ? v.styles : m,
    );
    final clonedSelected = cloned.contains(selected);
    final media = MediaQuery.of(context);
    final width = media.size.width;
    double d(double v) => v * width / kDesignWidth;

    Widget section(String text) => Padding(
      padding: EdgeInsets.only(left: d(4)),
      child: Text(
        text.toUpperCase(),
        style: inter(d(12), FontWeight.w600, C.text2, letterSpacing: d(12) * 0.08),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: C.bg,
        child: DecoratedBox(
          decoration: kTopGlowBackground,
          child: Column(
            children: [
              SizedBox(height: math.max(d(54), media.padding.top + d(8))),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: d(12)),
                  child: ClipRect(
                    child: Stack(
                      children: [
                        // circuit line, top right
                        Positioned(
                          right: d(8),
                          top: d(10),
                          width: d(90),
                          height: d(70),
                          child: const IgnorePointer(child: CustomPaint(painter: _CircuitPainter())),
                        ),
                        Positioned.fill(
                          child: Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(d(24), d(22), d(24), d(14)),
                                child: Column(
                                  children: [
                                    Text(
                                      'STEP 2 OF 5',
                                      textAlign: TextAlign.center,
                                      style: inter(d(11), FontWeight.w700, C.mint, letterSpacing: d(11) * 0.18),
                                    ),
                                    SizedBox(height: d(6)),
                                    Text(
                                      skinTitle('Choose Your Voice'),
                                      textAlign: TextAlign.center,
                                      style: inter(
                                        d(24),
                                        FontWeight.w700,
                                        C.text,
                                        letterSpacing: d(24) * 0.04,
                                        height: d(24) * 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // The list scrolls when it is taller than the screen (small phones, many cloned voices); Continue stays in view.
                              Expanded(
                                child: ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                                  child: ListView(
                                    padding: EdgeInsets.fromLTRB(d(16), 0, d(16), d(8)),
                                    children: [
                                      Semantics(
                                        button: true,
                                        label: 'Clone a new voice',
                                        child: GestureDetector(
                                          onTap: busy ? null : onClone,
                                          child: CustomPaint(
                                            foregroundPainter: _DashedBorder(radius: d(14), color: const Color(0x996E8EF5)),
                                            child: Container(
                                              height: d(60),
                                              padding: EdgeInsets.symmetric(horizontal: d(14) + 1),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: d(36),
                                                    height: d(36),
                                                    alignment: Alignment.center,
                                                    decoration: BoxDecoration(
                                                      borderRadius: BorderRadius.circular(d(10)),
                                                      color: tint(0.14),
                                                    ),
                                                    child: SizedBox(
                                                      width: d(20),
                                                      height: d(20),
                                                      child: const CustomPaint(painter: _Glyph(_GlyphKind.plus, C.mint)),
                                                    ),
                                                  ),
                                                  SizedBox(width: d(14)),
                                                  Expanded(
                                                    child: Column(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'Clone a new voice',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: inter(d(15), FontWeight.w600, C.text),
                                                        ),
                                                        SizedBox(height: d(2)),
                                                        Text(
                                                          'Record ~20 s or upload a file',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: inter(d(12), FontWeight.w400, C.text2),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  SizedBox(width: d(14)),
                                                  SizedBox(
                                                    width: d(18),
                                                    height: d(18),
                                                    child: const CustomPaint(painter: _Glyph(_GlyphKind.chevron, C.text2)),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (expressive.isNotEmpty) ...[
                                        SizedBox(height: d(16)),
                                        section('Expressive · $maxStyles styles'),
                                        SizedBox(height: d(8)),
                                        Row(
                                          children: [
                                            for (var i = 0; i < expressive.length; i++) ...[
                                              if (i > 0) SizedBox(width: d(10)),
                                              Expanded(
                                                child: Semantics(
                                                  button: true,
                                                  selected: expressive[i].name == selected,
                                                  child: GestureDetector(
                                                    onTap: () => onSelect(expressive[i].name),
                                                    child: Container(
                                                      height: d(60),
                                                      padding: EdgeInsets.symmetric(horizontal: d(12)),
                                                      decoration: _tile(expressive[i].name == selected, d(14)),
                                                      child: Row(
                                                        children: [
                                                          _avatar(expressive[i].name, expressive[i].name == selected, d(40)),
                                                          SizedBox(width: d(12)),
                                                          Expanded(
                                                            child: Column(
                                                              mainAxisAlignment: MainAxisAlignment.center,
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                Text(
                                                                  expressive[i].name,
                                                                  maxLines: 1,
                                                                  overflow: TextOverflow.ellipsis,
                                                                  style: inter(d(15), FontWeight.w600, C.text),
                                                                ),
                                                                const SizedBox(height: 1),
                                                                Text(
                                                                  '${expressive[i].styles} styles',
                                                                  maxLines: 1,
                                                                  overflow: TextOverflow.ellipsis,
                                                                  style: inter(d(12), FontWeight.w400, C.text2),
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
                                            ],
                                          ],
                                        ),
                                        if (examples.isNotEmpty) ...[
                                          SizedBox(height: d(8)),
                                          Row(
                                            children: [
                                              for (var i = 0; i < examples.length && i < 3; i++) ...[
                                                if (i > 0) SizedBox(width: d(8)),
                                                Expanded(
                                                  child: Semantics(
                                                    button: true,
                                                    label: 'Play example: ${examples[i].label}',
                                                    child: GestureDetector(
                                                      onTap: () => onPlayExample(examples[i].text),
                                                      child: Container(
                                                        height: d(44),
                                                        decoration: BoxDecoration(
                                                          borderRadius: BorderRadius.circular(d(22)),
                                                          border: Border.all(
                                                            color: playingExample == examples[i].text ? C.mint : C.border,
                                                          ),
                                                          color: playingExample == examples[i].text ? primaryTint(0.25) : _chip,
                                                        ),
                                                        child: Row(
                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                          children: [
                                                            SizedBox(
                                                              width: d(11),
                                                              height: d(11),
                                                              child: const CustomPaint(painter: _Glyph(_GlyphKind.play, C.mint)),
                                                            ),
                                                            SizedBox(width: d(6)),
                                                            Flexible(
                                                              child: Text(
                                                                examples[i].label,
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: inter(d(13), FontWeight.w500, C.text),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ],
                                      SizedBox(height: d(16)),
                                      section('Built-in'),
                                      SizedBox(height: d(8)),
                                      LayoutBuilder(
                                        builder: (context, box) {
                                          final w = (box.maxWidth - 4 * d(6)) / 5;
                                          return Wrap(
                                            spacing: d(6),
                                            runSpacing: d(6),
                                            children: [
                                              for (final name in all)
                                                Semantics(
                                                  button: true,
                                                  selected: name == selected,
                                                  child: GestureDetector(
                                                    onTap: () => onSelect(name),
                                                    child: Container(
                                                      width: w,
                                                      height: d(76),
                                                      decoration: _tile(name == selected, d(12)),
                                                      child: Stack(
                                                        children: [
                                                          Positioned.fill(
                                                            child: Padding(
                                                              padding: EdgeInsets.symmetric(vertical: d(8), horizontal: 2),
                                                              child: Column(
                                                                children: [
                                                                  _avatar(name, name == selected, d(34)),
                                                                  SizedBox(height: d(6)),
                                                                  FittedBox(
                                                                    fit: BoxFit.scaleDown,
                                                                    child: Text(
                                                                      name,
                                                                      maxLines: 1,
                                                                      style: inter(d(12), FontWeight.w600, C.text),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                          if (name == originalVoice)
                                                            Positioned(
                                                              top: d(1),
                                                              right: d(4),
                                                              child: Text(
                                                                'fastest',
                                                                style: inter(d(8), FontWeight.w600, C.mintLight),
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                      SizedBox(height: d(16)),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          section('Your cloned voices'),
                                          if (clonedSelected)
                                            GestureDetector(
                                              onTap: () => onDeleteCloned(selected),
                                              child: Text(
                                                'Delete "$selected"',
                                                style: inter(d(12), FontWeight.w600, C.warning2),
                                              ),
                                            ),
                                        ],
                                      ),
                                      SizedBox(height: d(8)),
                                      if (cloned.isEmpty)
                                        Container(
                                          height: d(44),
                                          alignment: Alignment.centerLeft,
                                          padding: EdgeInsets.symmetric(horizontal: d(14)),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(d(12)),
                                            border: Border.all(color: const Color(0xFF272E40)),
                                          ),
                                          child: Text(
                                            'None yet — clone one above',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: inter(d(13), FontWeight.w400, C.text2),
                                          ),
                                        )
                                      else
                                        Wrap(
                                          spacing: d(8),
                                          runSpacing: d(8),
                                          children: [
                                            for (final name in cloned)
                                              Semantics(
                                                button: true,
                                                selected: name == selected,
                                                child: GestureDetector(
                                                  onTap: () => onSelect(name),
                                                  child: Container(
                                                    height: d(44),
                                                    constraints: const BoxConstraints(minWidth: 64),
                                                    padding: EdgeInsets.symmetric(horizontal: d(14)),
                                                    decoration: _tile(name == selected, d(12)),
                                                    // as wide as the name (at least 64), not the whole row
                                                    child: Center(
                                                      widthFactor: 1,
                                                      child: Text(
                                                        name,
                                                        maxLines: 1,
                                                        style: inter(d(13), FontWeight.w600, C.text),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(d(16), d(16), d(16), d(24) + media.padding.bottom),
                                child: _ContinueButton(
                                  label: busy ? 'Preparing…' : 'Continue with $selected',
                                  onPressed: busy ? null : onContinue,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The primary action: the blue gradient with a soft glow; quiet while the app is busy.
class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.label, required this.onPressed, required this.d});
  final String label;
  final VoidCallback? onPressed;
  final double Function(double) d;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: d(58),
          padding: EdgeInsets.symmetric(horizontal: d(14)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(d(14)),
            gradient: disabled ? null : kPrimaryGradient,
            color: disabled ? _chip : null,
            border: disabled ? Border.all(color: C.border) : null,
            boxShadow: disabled ? null : [BoxShadow(color: const Color(0x734C6FE0), blurRadius: _blur(18))],
          ),
          child: Text(
            label,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: disabled ? inter(d(15), FontWeight.w600, C.text2) : inter(d(16), FontWeight.w700, Colors.white),
          ),
        ),
      ),
    );
  }
}

/// The circuit line in the top right corner (90 x 70 viewBox).
class _CircuitPainter extends CustomPainter {
  const _CircuitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 90, size.height / 70);
    final line = Paint()
      ..color = C.tileBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(
      Path()
        ..moveTo(2, 6)
        ..lineTo(58, 6)
        ..lineTo(72, 20)
        ..lineTo(72, 66),
      line,
    );
    final fill = Paint()..color = const Color(0xFF111520);
    for (final c in const [Offset(2, 6), Offset(72, 66)]) {
      canvas.drawCircle(c, 2.5, fill);
      canvas.drawCircle(c, 2.5, line);
    }
  }

  @override
  bool shouldRepaint(_CircuitPainter old) => false;
}

/// A 1 pt dashed rounded border (React Native borderStyle: 'dashed').
class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.radius, required this.color});
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.5), Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double t = 0; t < m.length; t += 6) {
        canvas.drawPath(m.extractPath(t, math.min(t + 3, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.radius != radius || old.color != color;
}

enum _GlyphKind { plus, chevron, play }

/// The design's line icons (24 x 24 viewBox, React Native: react-native-svg paths), scaled to the paint size.
class _Glyph extends CustomPainter {
  const _Glyph(this.kind, this.color);
  final _GlyphKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2 * u;
    switch (kind) {
      case _GlyphKind.plus:
        canvas.drawLine(Offset(12 * u, 5 * u), Offset(12 * u, 19 * u), paint);
        canvas.drawLine(Offset(5 * u, 12 * u), Offset(19 * u, 12 * u), paint);
      case _GlyphKind.chevron:
        canvas.drawPath(
          Path()
            ..moveTo(9 * u, 6 * u)
            ..lineTo(15 * u, 12 * u)
            ..lineTo(9 * u, 18 * u),
          paint,
        );
      case _GlyphKind.play:
        canvas.drawPath(
          Path()
            ..moveTo(7 * u, 4 * u)
            ..lineTo(7 * u, 20 * u)
            ..lineTo(20 * u, 12 * u)
            ..close(),
          Paint()..color = color,
        );
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => old.kind != kind || old.color != color;
}
