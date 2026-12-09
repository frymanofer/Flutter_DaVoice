// "Purple Blue" design tokens: the same values as the React Native example_car_agent's default skin (src/redesign/theme.ts,
// SKINS.purpleBlue). The React Native app can also switch to the green skin; this app shows Purple Blue only.
import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF0C0F14);
  static const panel = Color(0xFF121622);
  // Controls (secondary buttons, segments, chips) and selectable tiles.
  static const carbon = Color(0xFF1C2130);
  static const carbon2 = Color(0xFF121622);
  static const tile = Color(0xFF1C2130);
  static const tileBorder = Color(0xFF3A4460);
  static const controlBorder = Color(0xFF3A4460);
  // The panel behind the controls fades from a deep blue at the top to near black.
  static const panelTop = Color(0xFF1D2550);
  static const panelMid = Color(0xFF0C0F14);
  static const panelBottom = Color(0xFF0A0C10);
  static const titanium = Color(0xFF2E3548);
  static const olive = Color(0xFF2E3548);

  /// emerald = the solid primary (buttons, selected segments); mint = the accent (borders, icons, highlights). The names are
  /// the React Native theme's (they come from the green skin).
  static const emerald = Color(0xFF344FAA);
  static const mint = Color(0xFF6E8EF5);
  static const mintLight = Color(0xFFA1B9E9);
  static const mintPale = Color(0xFFDCE5FB);
  static const text = Color(0xFFF9FAFB);
  static const text2 = Color(0xFFA3ADC6);
  static const tag = Color(0xFFC9D1E6);
  static const onPrimary = Color(0xFFFFFFFF);
  static const warning = Color(0xFFF59E0B);
  static const warning2 = Color(0xFFFBBF24);
  static const vent = Color(0xFF60A5FA);

  /// Borders: quiet (cards) and the selected item's; the selected item's fill.
  static const border = Color(0xFF2E3548);
  static const selectedBorder = Color(0xFFA1B9E9);
  static const selectedBg = Color(0xFF26346A);

  /// Light text on dark accent tints (a reply, a hint).
  static const accentText = Color(0xFFC3D2F7);

  /// Dark surfaces and lines (s1 darkest .. s3; l1..l3 dividers / control borders).
  static const s1 = Color(0xFF121622);
  static const s2 = Color(0xFF161B28);
  static const s3 = Color(0xFF1C2130);
  static const l1 = Color(0xFF2E3548);
  static const l2 = Color(0xFF2E3548);
  static const l3 = Color(0xFF2E3548);

  /// The card that carries the screen's main message.
  static const messageCard = Color(0xFF1C2130);
}

/// The accent at an opacity: tint(0.3) = the accent, 30 % opaque (React Native: tint).
Color tint(double a) => C.mint.withValues(alpha: a);

/// The solid primary at an opacity (React Native: primaryTint).
Color primaryTint(double a) => C.emerald.withValues(alpha: a);

/// A screen title in the skin's case: Purple Blue titles are in capitals (React Native: title()).
String skinTitle(String t) => t.toUpperCase();

/// Inter, as in the React Native app (assets/fonts/Inter-*.ttf, one family with five weights in pubspec.yaml).
const kFont = 'Inter';

TextStyle inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: kFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height == null ? null : height / size,
  letterSpacing: letterSpacing,
);

const kPrimaryGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF3E5BC2), Color(0xFF344FAA)],
);
const kPanelGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF1D2550), Color(0xFF0C0F14), Color(0xFF0A0C10)],
  stops: [0, 0.38, 1],
);

/// Dims the decorative header (carbon weave, bar) so it stays behind the content.
const kHeaderScrim = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xB8080A10), Color(0x80080A10)],
);

/// The glow of a primary action.
const kPrimaryGlow = [BoxShadow(color: Color(0x993E5BC2), blurRadius: 26)];
const kGlow = [BoxShadow(color: Color(0x596E8EF5), blurRadius: 12)];

/// Lifts a control off the background.
const kLift = [
  BoxShadow(color: Color(0x99000000), offset: Offset(0, 6), blurRadius: 16),
];

/// The screen background of the Purple Blue setup screens: a blue glow at the top fading into the background
/// (React Native: radial-gradient(ellipse 130% 55% at 50% 0%, #1D2550 0%, #0C0F14 70%)).
const kTopGlowBackground = BoxDecoration(
  color: C.bg,
  gradient: RadialGradient(
    center: Alignment.topCenter,
    radius: 1.3,
    colors: [Color(0xFF1D2550), Color(0xFF0C0F14)],
    stops: [0, 0.7],
  ),
);

/// The designs are drawn on a 390 pt wide phone.
const kDesignWidth = 390.0;
