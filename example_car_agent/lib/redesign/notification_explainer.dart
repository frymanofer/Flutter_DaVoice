// The card before Android's notification prompt (2026-12-09 user: the plain system-style dialog was unclear). Same text and look as
// the React Native car agent's src/redesign/NotificationExplainer.tsx.
import 'package:flutter/material.dart';

import 'theme.dart';

const notificationTitle = 'Allow Notifications';
const notificationReason =
    'Please allow notifications on the following screen. This allows the app to listen for the wake word and commands, and to talk back, while the app is in the background.';

/// Shows the card; completes when the user taps Continue (or closes it).
Future<void> showNotificationExplainer(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: const Color(0xB804060C),
  builder: (dialogContext) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.all(24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF3A4460)),
          color: const Color(0xFF121622),
          gradient: const RadialGradient(
            center: Alignment.topCenter,
            radius: 1.2,
            colors: [Color(0xFF1D2550), Color(0xFF121622)],
            stops: [0, 0.7],
          ),
          boxShadow: const [BoxShadow(color: Color(0x99000000), offset: Offset(0, 16), blurRadius: 40)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: C.mint, width: 2),
                // the card's color under the tint: Flutter draws a shadow under the whole circle
                color: Color.alphaBlend(const Color(0x59344FAA), const Color(0xFF161C34)),
                boxShadow: const [BoxShadow(color: Color(0x8C6E8EF5), blurRadius: 22)],
              ),
              child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 18),
            Semantics(
              header: true,
              child: Text(notificationTitle, textAlign: TextAlign.center, style: inter(21, FontWeight.w700, C.text)),
            ),
            const SizedBox(height: 10),
            Text(notificationReason, textAlign: TextAlign.center, style: inter(15, FontWeight.w400, const Color(0xFFC9D1E6), height: 22)),
            const SizedBox(height: 24),
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: () => Navigator.of(dialogContext).pop(),
                child: Container(
                  height: 54,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x8CAFC1FF)),
                    gradient: kPrimaryGradient,
                    boxShadow: kPrimaryGlow,
                  ),
                  child: Text('Continue', style: inter(17, FontWeight.w700, Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
