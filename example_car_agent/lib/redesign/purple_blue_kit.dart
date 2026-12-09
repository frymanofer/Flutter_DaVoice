// The Purple Blue screens' line icons and decorations, drawn from the same SVG path data as the React Native example_car_agent
// (src/redesign/*PurpleBlue.tsx, react-native-svg). The app has no SVG package: parseSvgPath reads the path commands the
// designs use (M L H V C A Z, absolute and relative). Also the screens' frame (PbScreen) and the design scale.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

final _token = RegExp(
  r'[MmLlHhVvCcAaZz]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?',
);

/// An SVG path's `d` as a Flutter [Path], in the SVG's own coordinates.
Path parseSvgPath(String d) {
  final tokens = _token.allMatches(d).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  var cmd = 'M';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.moveTo(x, y);
        sx = x;
        sy = y;
        // more pairs after a move are lines
        cmd = rel ? 'l' : 'L';
      case 'L':
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.lineTo(x, y);
      case 'H':
        final nx = n();
        x = rel ? x + nx : nx;
        path.lineTo(x, y);
      case 'V':
        final ny = n();
        y = rel ? y + ny : ny;
        path.lineTo(x, y);
      case 'C':
        final v = [n(), n(), n(), n(), n(), n()];
        final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
        path.cubicTo(
          ox + v[0],
          oy + v[1],
          ox + v[2],
          oy + v[3],
          ox + v[4],
          oy + v[5],
        );
        x = ox + v[4];
        y = oy + v[5];
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n();
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large != 0,
          clockwise: sweep != 0,
        );
      case 'Z':
        path.close();
        x = sx;
        y = sy;
      default:
        i++; // not used by the designs
    }
  }
  return path;
}

/// One shape of a [PbSvg]: a path (SVG `d`) or a circle, filled and/or stroked.
class PbShape {
  PbShape.path(
    String d, {
    this.stroke,
    this.strokeWidth = 1,
    this.fill,
    this.round = true,
  }) : path = parseSvgPath(d);
  PbShape.circle(
    double cx,
    double cy,
    double r, {
    this.stroke,
    this.strokeWidth = 1,
    this.fill,
    this.round = true,
  }) : path = Path()
         ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
  final Path path;
  final Color? stroke;
  final double strokeWidth;
  final Color? fill;

  /// Round caps and joins (strokeLinecap / strokeLinejoin="round"); otherwise SVG's defaults (butt, miter).
  final bool round;
}

/// A small SVG drawing: [shapes] in a [viewBox], scaled to [size] (React Native: `<Svg width height viewBox>`).
class PbSvg extends StatelessWidget {
  const PbSvg({
    super.key,
    required this.size,
    required this.viewBox,
    required this.shapes,
  });
  final Size size;
  final Size viewBox;
  final List<PbShape> shapes;

  /// A 24 × 24 line icon: one stroked path.
  factory PbSvg.icon(
    String d, {
    required double size,
    required Color color,
    double strokeWidth = 2,
  }) => PbSvg(
    size: Size.square(size),
    viewBox: const Size.square(24),
    shapes: [PbShape.path(d, stroke: color, strokeWidth: strokeWidth)],
  );

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _PbSvgPainter(viewBox, shapes));
}

class _PbSvgPainter extends CustomPainter {
  _PbSvgPainter(this.viewBox, this.shapes);
  final Size viewBox;
  final List<PbShape> shapes;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / viewBox.width, size.height / viewBox.height);
    for (final s in shapes) {
      if (s.fill != null) {
        canvas.drawPath(s.path, Paint()..color = s.fill!);
      }
      if (s.stroke != null) {
        canvas.drawPath(
          s.path,
          Paint()
            ..color = s.stroke!
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.strokeWidth
            ..strokeCap = s.round ? StrokeCap.round : StrokeCap.butt
            ..strokeJoin = s.round ? StrokeJoin.round : StrokeJoin.miter,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PbSvgPainter old) =>
      old.shapes != shapes || old.viewBox != viewBox;
}

/// Scales a design size (the designs are drawn on a 390 pt wide phone) to this screen (React Native: d(v) = v * width / 390).
double Function(double) designScale(BuildContext context) {
  final s = MediaQuery.sizeOf(context).width / kDesignWidth;
  return (v) => v * s;
}

/// The frame of a Purple Blue setup screen: the blue glow at the top, light status bar icons, the space under the status bar
/// (React Native: `<View style={{ height: Math.max(d(54), sb + d(8)) }} />`) and the content [child] with 12 pt side margins.
class PbScreen extends StatelessWidget {
  const PbScreen({super.key, required this.child, this.margin = true});
  final Widget child;

  /// The 12 pt side margins and the top space (false: the child lays out the whole screen).
  final bool margin;
  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: C.bg,
        child: DecoratedBox(
          decoration: kTopGlowBackground,
          child: margin
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: math.max(d(54), top + d(8))),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: d(12)),
                        child: child,
                      ),
                    ),
                  ],
                )
              : child,
        ),
      ),
    );
  }
}
