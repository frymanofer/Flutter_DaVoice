// Screen 1 · Language, "Purple Blue" (React Native: src/redesign/LanguagePurpleBlue.tsx, from the designer's Skin Puple Blue
// Main.dc.html / screens/01_Language.png). The picture (assets/images/redesign/lang_bg_blue.jpg) fills the width, top-aligned; its
// title and grille logo are part of it. Its drawn status bar (top 26 pt) and drawn button (faded out from 560 pt) are hidden. On
// top, live: the selected circle, the caption, the scrolling list and the button. Values in pt on the 390 x 844 design, scaled
// with the screen width (d); only the button and the list's bottom follow the screen's bottom.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'other_languages.dart';
import 'theme.dart';

const _kBackground = 'assets/images/redesign/lang_bg_blue.jpg';
const _kBackgroundAspect = 1376 / 768;

// The designer's colors (LanguagePurpleBlue.tsx).
const _bg = Color(0xFF0C0F14);
const _rackBg = Color(0xFF121622);
const _pale = Color(0xFFDCE6FF);
const _lineBlue = Color(0xFF4C6FE0);

/// A CSS blur radius (React Native boxShadow) as a Flutter BoxShadow blurRadius (CSS: sigma = blur / 2).
double _blur(double css) => math.max(0, (css / 2 - 0.5) / 0.57735);

class HoodLanguage {
  const HoodLanguage({
    required this.id,
    required this.code,
    required this.shortName,
    required this.name,
    required this.sizeMB,
    required this.installed,
    this.tuned,
  });
  final String id;

  /// "PT-BR"
  final String code;

  /// "Português" on the tile and the engine
  final String shortName;

  /// "Português do Brasil" on the button
  final String name;
  final int sizeMB;
  final bool installed;

  /// Car agent: true = the model is tuned for this language; false = Basic (every action is asked first); null = not shown.
  final bool? tuned;

  String get tunedLabel => tuned == null ? '' : (tuned! ? ' · Tuned' : ' · Basic');
}

class LanguageHoodScreen extends StatefulWidget {
  const LanguageHoodScreen({
    super.key,
    required this.languages,
    required this.defaultId,
    required this.onInstall,
  });
  final List<HoodLanguage> languages;
  final String defaultId;
  final ValueChanged<String> onInstall;
  @override
  State<LanguageHoodScreen> createState() => _LanguageHoodScreenState();
}

class _LanguageHoodScreenState extends State<LanguageHoodScreen>
    with SingleTickerProviderStateMixin {
  late String _picked = widget.languages.any((l) => l.id == widget.defaultId)
      ? widget.defaultId
      : widget.languages.first.id;
  // the selected circle's glow breathes (dvRing, 2.8 s)
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);
  final _scroll = ScrollController();
  // the list's scroll bar: (thumb length, thumb position), both 0..1
  final _bar = ValueNotifier<(double, double)>((1, 0));

  @override
  void dispose() {
    _ring.dispose();
    _scroll.dispose();
    _bar.dispose();
    super.dispose();
  }

  bool _onScrollMetrics(ScrollMetrics m) {
    final content = m.maxScrollExtent - m.minScrollExtent + m.viewportDimension;
    final thumb = math.min(1.0, m.viewportDimension / math.max(content, 1));
    final pos = m.maxScrollExtent > m.minScrollExtent
        ? ((m.pixels - m.minScrollExtent) / (m.maxScrollExtent - m.minScrollExtent)).clamp(0.0, 1.0)
        : 0.0;
    _bar.value = (thumb, pos);
    return false;
  }

  // as the React Native Purple Blue screen: no " · Tuned" (both offered languages are; the caption says it)
  String _size(HoodLanguage l) => l.installed ? 'Installed' : '${l.sizeMB} MB';

  @override
  Widget build(BuildContext context) {
    final langs = widget.languages;
    final current = langs.firstWhere(
      (l) => l.id == _picked,
      orElse: () => langs.first,
    );
    // The list follows the app's language order (flow/app_language.dart, best quality first); the default is preselected, not moved up.
    final rack = langs;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: _bg,
        child: LayoutBuilder(
          builder: (context, box) {
            final s = box.maxWidth / kDesignWidth;
            double d(double v) => v * s;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: box.maxWidth,
                  height: box.maxWidth * _kBackgroundAspect,
                  child: Image.asset(_kBackground, fit: BoxFit.fill),
                ),
                // hide the drawn status bar: solid to 26 pt, fading out by 42 pt
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: d(42),
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_bg, _bg, Color(0x000C0F14)],
                          stops: [0, 0.62, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                // fade the picture out from 560 pt (its drawn button below), then the background
                Positioned(
                  left: 0,
                  right: 0,
                  top: d(560),
                  height: d(80),
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x000C0F14), _bg],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: d(640) - 1,
                  bottom: 0,
                  child: const IgnorePointer(child: ColoredBox(color: _bg)),
                ),
                // The title is painted in the picture; this one is its text for screen readers, laid over it unseen.
                Positioned(
                  left: 0,
                  right: 0,
                  top: d(40),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'CHOOSE YOUR LANGUAGE',
                      textAlign: TextAlign.center,
                      style: inter(d(22), FontWeight.w800, Colors.transparent),
                    ),
                  ),
                ),
                // the caption (English and Brazilian Portuguese only; the picture's painted "11 LANGUAGES" was removed from it)
                Positioned(
                  left: d(20),
                  top: d(364),
                  width: d(146),
                  child: IgnorePointer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${langs.length} LANGUAGES',
                          style: inter(
                            d(10),
                            FontWeight.w700,
                            C.mintLight,
                            letterSpacing: d(10) * 0.18,
                          ),
                        ),
                        SizedBox(height: d(4)),
                        Text(
                          langs.any((l) => l.tuned == false)
                              ? 'Tuned: full car agent. Basic: asks before every action.'
                              : 'Tuned for the car agent. Other languages: contact DaVoice.',
                          style: inter(
                            d(12),
                            FontWeight.w400,
                            _pale,
                            height: d(12) * 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // the selected language, over the drawn circle
                Positioned(
                  left: d(133),
                  top: d(214),
                  width: d(128),
                  height: d(128),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: FadeTransition(
                            opacity: Tween(begin: 0.6, end: 1.0).animate(
                              CurvedAnimation(parent: _ring, curve: Curves.easeInOut),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: const Color(0xD96E8EF5), blurRadius: _blur(28)),
                                  BoxShadow(color: const Color(0x804C6FE0), blurRadius: _blur(60)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            // solid underneath, so the circle drawn in the picture never shows through the live text
                            color: const Color(0xFF161B30),
                            boxShadow: [
                              BoxShadow(color: const Color(0x994C6FE0), blurRadius: _blur(18)),
                              BoxShadow(color: const Color(0x594C6FE0), blurRadius: _blur(44)),
                            ],
                          ),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                radius: 0.7071,
                                colors: [Color(0xF7283050), Color(0xF7121628)],
                                stops: [0, 0.75],
                              ),
                            ),
                            // inset 0 0 22px rgba(76, 111, 224, 0.3), then the 2.5 pt border
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: _lineBlue, width: 2.5),
                                gradient: RadialGradient(
                                  radius: 0.5,
                                  colors: const [Color(0x004C6FE0), Color(0x004C6FE0), Color(0x404C6FE0)],
                                  stops: [0, 1 - 22 / d(64), 1],
                                ),
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'SELECTED',
                                      style: inter(
                                        d(10),
                                        FontWeight.w700,
                                        C.mint,
                                        letterSpacing: d(10) * 0.18,
                                      ),
                                    ),
                                    SizedBox(height: d(2)),
                                    Text(
                                      current.code,
                                      style: inter(
                                        d(24),
                                        FontWeight.w800,
                                        C.text,
                                        letterSpacing: d(24) * 0.02,
                                      ),
                                    ),
                                    SizedBox(height: d(2)),
                                    Text(
                                      current.shortName,
                                      style: inter(d(13), FontWeight.w400, _pale),
                                    ),
                                    SizedBox(height: d(2)),
                                    Text(
                                      _size(current),
                                      style: inter(d(12), FontWeight.w400, C.text2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // the language list: the only part that scrolls
                Positioned(
                  left: d(180),
                  right: d(14),
                  top: d(346),
                  bottom: d(90) + bottomInset,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(d(16)),
                      boxShadow: [
                        BoxShadow(color: const Color(0x8C000000), offset: const Offset(0, 12), blurRadius: _blur(30)),
                      ],
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(d(16)),
                      border: Border.all(color: C.tileBorder),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(d(16)),
                      child: ColoredBox(
                        color: _rackBg,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  NotificationListener<ScrollMetricsNotification>(
                                    onNotification: (n) => _onScrollMetrics(n.metrics),
                                    child: NotificationListener<ScrollUpdateNotification>(
                                      onNotification: (n) => _onScrollMetrics(n.metrics),
                                      child: ScrollConfiguration(
                                        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                                        child: ListView.separated(
                                          controller: _scroll,
                                          padding: EdgeInsets.fromLTRB(d(10), d(10), d(6), d(14)),
                                          itemCount: rack.length + 1,
                                          separatorBuilder: (_, _) => SizedBox(height: d(9)),
                                          itemBuilder: (context, i) {
                                            // any other language: contact DaVoice (email or copy the address)
                                            if (i == rack.length) return _ContactTile(d: d);
                                            final lang = rack[i];
                                            final on = lang.id == _picked;
                                            return Semantics(
                                              inMutuallyExclusiveGroup: true,
                                              checked: on,
                                              button: true,
                                              label: '${lang.code} ${lang.shortName}',
                                              child: GestureDetector(
                                                onTap: () => setState(() => _picked = lang.id),
                                                child: _Tile(
                                                  d: d,
                                                  decoration: on ? _tileOn(d) : _tileOff(d),
                                                  title: Text.rich(
                                                    TextSpan(
                                                      children: [
                                                        TextSpan(text: lang.code),
                                                        // the design sets the dot tight: the spaces are there for the text, not the eye
                                                        TextSpan(text: ' ', style: TextStyle(fontSize: d(2))),
                                                        const TextSpan(text: '•', style: TextStyle(color: C.mint)),
                                                        TextSpan(text: ' ', style: TextStyle(fontSize: d(2))),
                                                        TextSpan(text: lang.shortName),
                                                      ],
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: inter(d(14), FontWeight.w700, C.text),
                                                  ),
                                                  subtitle: Text(
                                                    _size(lang),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: inter(d(12), FontWeight.w400, C.text2),
                                                  ),
                                                  icon: CustomPaint(
                                                    painter: on
                                                        ? const _Glyph(_GlyphKind.check, C.mintLight, 2.6)
                                                        : const _Glyph(_GlyphKind.download, Color(0xFF7D879F), 2),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    height: d(36),
                                    child: const IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Color(0x00121622), _rackBg],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // the scroll bar
                            IgnorePointer(
                              child: SizedBox(
                                width: d(10),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(2, d(12), d(10) - 5, d(12)),
                                  child: ValueListenableBuilder<(double, double)>(
                                    valueListenable: _bar,
                                    builder: (context, bar, _) => LayoutBuilder(
                                      builder: (context, track) {
                                        final (thumb, pos) = bar;
                                        return Stack(
                                          children: [
                                            Positioned.fill(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF1E2433),
                                                  borderRadius: BorderRadius.circular(2),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              top: track.maxHeight * pos * (1 - thumb),
                                              height: track.maxHeight * thumb,
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF77A1DD),
                                                  borderRadius: BorderRadius.circular(2),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Install / continue, over the background band at the bottom
                Positioned(
                  left: d(16),
                  right: d(16),
                  bottom: d(20) + bottomInset,
                  child: Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: () => widget.onInstall(current.id),
                      child: Container(
                        height: d(56),
                        padding: EdgeInsets.symmetric(horizontal: d(16)),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(d(14)),
                          gradient: kPrimaryGradient,
                          boxShadow: [
                            BoxShadow(color: const Color(0x73344FAA), offset: const Offset(0, 8), blurRadius: _blur(24)),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: d(20),
                              height: d(20),
                              child: const CustomPaint(painter: _Glyph(_GlyphKind.mic, Colors.white, 2.2)),
                            ),
                            SizedBox(width: d(10)),
                            Flexible(
                              child: Text(
                                current.installed
                                    ? 'Continue with ${current.name}'
                                    : 'Install ${current.name} · ${current.sizeMB} MB',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: inter(d(16), FontWeight.w700, Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// The selected tile: #1A2030 under rgba(52, 79, 170, 0.28), the pale blue border and a soft glow.
BoxDecoration _tileOn(double Function(double) d) => BoxDecoration(
  color: Color.alphaBlend(const Color(0x47344FAA), const Color(0xFF1A2030)),
  borderRadius: BorderRadius.circular(d(12)),
  border: Border.all(color: C.mintLight),
  boxShadow: [BoxShadow(color: const Color(0x596E8EF5), blurRadius: _blur(14))],
);

BoxDecoration _tileOff(double Function(double) d) => BoxDecoration(
  color: C.carbon,
  borderRadius: BorderRadius.circular(d(12)),
  border: Border.all(color: C.border),
);

/// A tile of the list: two lines, and an icon at the right.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.d,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.decoration,
    this.dashed = false,
  });
  final double Function(double) d;
  final Widget title;
  final Widget subtitle;
  final Widget icon;
  final BoxDecoration? decoration;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      height: d(56),
      padding: EdgeInsets.only(left: d(12), right: d(32)),
      decoration: decoration,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // a long name shrinks to fit rather than being cut
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: title),
                SizedBox(height: d(2)),
                subtitle,
              ],
            ),
          ),
          // centered on the right, d(10) from the edge (the content box is inside the 1 pt border and the padding)
          Positioned(
            right: d(10) - d(32) - 1,
            top: d(28) - 1 - d(8.5),
            width: d(17),
            height: d(17),
            child: icon,
          ),
        ],
      ),
    );
    return dashed ? CustomPaint(foregroundPainter: _DashedBorder(radius: d(12), color: C.tileBorder), child: tile) : tile;
  }
}

/// The list's last tile: "Other languages / Contact DaVoice" opens the contact sheet (other_languages.dart).
class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.d});
  final double Function(double) d;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Other languages: contact DaVoice',
      child: GestureDetector(
        key: const ValueKey('language:other'),
        onTap: () => unawaited(showOtherLanguagesSheet(context)),
        child: _Tile(
          d: d,
          dashed: true,
          decoration: BoxDecoration(
            color: const Color(0xFF141927),
            borderRadius: BorderRadius.circular(d(12)),
            // the dashes are painted over it (_DashedBorder); this keeps the content where the other tiles have it
            border: Border.all(color: Colors.transparent),
          ),
          title: Text(
            otherLanguagesTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: inter(d(14), FontWeight.w700, C.text),
          ),
          subtitle: Text(
            otherLanguagesSubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: inter(d(12), FontWeight.w400, C.mintLight),
          ),
          icon: const CustomPaint(painter: _Glyph(_GlyphKind.mail, C.mintLight, 2)),
        ),
      ),
    );
  }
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

enum _GlyphKind { check, download, mic, mail }

/// The design's line icons (24 x 24 viewBox, React Native: react-native-svg paths), scaled to the paint size.
class _Glyph extends CustomPainter {
  const _Glyph(this.kind, this.color, this.stroke);
  final _GlyphKind kind;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = stroke * u;
    Offset p(double x, double y) => Offset(x * u, y * u);
    switch (kind) {
      case _GlyphKind.check:
        canvas.drawPath(
          Path()
            ..moveTo(5 * u, 12 * u)
            ..lineTo(10 * u, 17 * u)
            ..lineTo(19 * u, 7 * u),
          paint,
        );
      case _GlyphKind.download:
        canvas.drawLine(p(12, 3), p(12, 15), paint);
        canvas.drawPath(
          Path()
            ..moveTo(7 * u, 10 * u)
            ..lineTo(12 * u, 15 * u)
            ..lineTo(17 * u, 10 * u),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(4 * u, 17 * u)
            ..lineTo(4 * u, 20 * u)
            ..lineTo(20 * u, 20 * u)
            ..lineTo(20 * u, 17 * u),
          paint,
        );
      case _GlyphKind.mic:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(9 * u, 3 * u, 6 * u, 11 * u), Radius.circular(3 * u)), paint);
        canvas.drawPath(
          Path()
            ..moveTo(5 * u, 11 * u)
            ..arcToPoint(p(19, 11), radius: Radius.circular(7 * u), clockwise: false),
          paint,
        );
        canvas.drawLine(p(12, 18), p(12, 21), paint);
      case _GlyphKind.mail:
        // OtherLanguages.tsx MailIcon: the envelope and its flap, 2 px lines
        paint
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..strokeJoin = StrokeJoin.miter;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(3 * u, 6 * u, 18 * u, 13 * u).deflate(stroke / 2), Radius.circular(2 * u)),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3 * u + stroke / 2, 7.8 * u)
            ..lineTo(12 * u, 13.4 * u)
            ..lineTo(21 * u - stroke / 2, 7.8 * u),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => old.kind != kind || old.color != color || old.stroke != stroke;
}
