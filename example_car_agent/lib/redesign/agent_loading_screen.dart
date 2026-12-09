// Screen 7 · Agent loading (React Native: src/redesign/AgentLoadingScreen.tsx; the Purple Blue skin: AgentLoadingPurpleBlue.tsx):
// download the model, load it into memory, warm up.
import 'package:flutter/material.dart';

import 'purple_blue_kit.dart';
import 'theme.dart';

// The Purple Blue designer's colors (React Native: AgentLoadingPurpleBlue.tsx).
const _accent = Color(0xFF6E8EF5);
const _text = Color(0xFFF9FAFB);
const _muted = Color(0xFFA3ADC6);
const _line = Color(0xFF3A4460);
const _card = Color(0xFF141824);

class LoadingStage {
  const LoadingStage({
    required this.key,
    required this.label,
    required this.detail,
    this.progress,
  });
  final String key;
  final String label;
  final String detail;
  final int? progress;
}

class AgentLoadingScreen extends StatelessWidget {
  const AgentLoadingScreen({
    super.key,
    required this.modelName,
    required this.stages,
    required this.activeIndex,
    required this.seconds,
    required this.error,
    required this.onBack,
    required this.onRetry,
  });
  final String modelName;
  final List<LoadingStage> stages;

  /// Index of the running stage; -1 when it failed.
  final int activeIndex;
  final int seconds;
  final String? error;
  final VoidCallback onBack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final d = designScale(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PbScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the stages scroll on a short screen (or with a long error); the buttons stay in view
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(d(24), d(28), d(24), d(22)),
                    child: Column(
                      children: [
                        Text(
                          'STEP 5 OF 5 · FIRST START ONLY',
                          textAlign: TextAlign.center,
                          style: inter(
                            d(11),
                            FontWeight.w700,
                            _accent,
                            letterSpacing: d(11) * 0.18,
                          ),
                        ),
                        SizedBox(height: d(8)),
                        Text(
                          skinTitle('Starting the car agent'),
                          textAlign: TextAlign.center,
                          style: inter(
                            d(24),
                            FontWeight.w700,
                            _text,
                            height: d(24) * 1.2,
                            letterSpacing: d(24) * 0.04,
                          ),
                        ),
                        if (modelName.isNotEmpty) ...[
                          SizedBox(height: d(8)),
                          Text(
                            '$modelName · on-device',
                            textAlign: TextAlign.center,
                            style: inter(
                              d(14),
                              FontWeight.w400,
                              _muted,
                              height: d(14) * 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: d(16)),
                    padding: EdgeInsets.symmetric(
                      horizontal: d(16),
                      vertical: d(6),
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(d(14)),
                      border: Border.all(color: const Color(0xFF272E40)),
                      color: _card,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < stages.length; i++) _row(d, i),
                      ],
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(d(20), d(14), d(20), 0),
                      child: Text(
                        error!,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: inter(
                          d(13),
                          FontWeight.w500,
                          C.warning2,
                          height: d(18),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(d(16), d(16), d(16), d(24) + bottom),
            child: Row(
              children: [
                Expanded(
                  child: _button(
                    d,
                    label: 'Back',
                    onTap: onBack,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(d(14)),
                      border: Border.all(color: _line),
                      color: const Color(0xFF1A1F2B),
                    ),
                    style: inter(d(16), FontWeight.w600, _text),
                  ),
                ),
                SizedBox(width: d(10)),
                Expanded(
                  flex: 2,
                  child: error != null
                      ? _button(
                          d,
                          label: 'Retry',
                          onTap: onRetry,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(d(14)),
                            gradient: kPrimaryGradient,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0x734C6FE0),
                                blurRadius: d(18),
                              ), // rgba(76, 111, 224, 0.45)
                            ],
                          ),
                          style: inter(d(16), FontWeight.w700, Colors.white),
                        )
                      : _button(
                          d,
                          label: 'Opens when ready',
                          onTap: null,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(d(14)),
                            color: const Color(0xFF1E2433),
                          ),
                          style: inter(d(15), FontWeight.w600, _muted),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(
    double Function(double) d, {
    required String label,
    required VoidCallback? onTap,
    required BoxDecoration decoration,
    required TextStyle style,
  }) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: d(58),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: d(8)),
        decoration: decoration,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        ),
      ),
    ),
  );

  Widget _row(double Function(double) d, int i) {
    final stage = stages[i];
    final done = activeIndex > i;
    final active = activeIndex == i;
    final detail = done
        ? '${stage.detail.isNotEmpty ? '${stage.detail} · ' : ''}done'
        : active
        ? [stage.detail, '$seconds s'].where((s) => s.isNotEmpty).join(' · ')
        : stage.detail;
    return Container(
      padding: EdgeInsets.symmetric(vertical: d(12)),
      decoration: i < stages.length - 1
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF1E2433))),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: d(28),
            height: d(28),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // the card's color inside the ring: a Flutter shadow is drawn under the whole circle, a CSS one only outside
              color: done ? const Color(0xFF344FAA) : _card,
              border: done
                  ? null
                  : Border.all(color: active ? _accent : _line, width: 2),
              boxShadow: active
                  ? const [BoxShadow(color: Color(0x996E8EF5), blurRadius: 10)]
                  : null,
            ),
            child: done
                ? PbSvg.icon(
                    'm5 12 5 5 9-10',
                    size: d(16),
                    color: Colors.white,
                    strokeWidth: 3,
                  )
                : Text(
                    '${i + 1}',
                    style: inter(
                      d(13),
                      FontWeight.w700,
                      active ? _accent : _muted,
                    ),
                  ),
          ),
          SizedBox(width: d(14)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: done || active ? 0 : d(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.label,
                    style: !done && !active
                        ? inter(d(15), FontWeight.w400, _muted)
                        : inter(d(15), FontWeight.w600, _text),
                  ),
                  if (detail.isNotEmpty) ...[
                    SizedBox(height: active ? d(6) : d(2)),
                    Text(
                      detail,
                      style:
                          inter(
                            d(13),
                            FontWeight.w400,
                            active ? const Color(0xFFD1D5DB) : _muted,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                  if (active && stage.progress != null) ...[
                    SizedBox(height: d(6)),
                    Container(
                      height: d(6),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(d(3)),
                        color: const Color(0xFF1E2433),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: stage.progress!.clamp(0, 100) / 100,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(d(3)),
                            color: _accent,
                            boxShadow: const [
                              BoxShadow(color: _accent, blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
