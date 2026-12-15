// lib/features/festive/festive_widgets.dart
//
// The in-layout Christmas decorations: a warm string-lights strip, the
// top-of-screen overlay that drapes it across every page, and the greeting
// banner on the home screen. All plain widgets — the date gating lives in
// FestiveSeason, and callers only build them while
// FestiveSeason.decorationsOn() is true.
//
// Design note: the decorations stay inside TSL's own palette — brand green
// plus a single warm gold — and the lights shimmer rather than blink. A
// finance app can read as festive without reading as a toy shop.

import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'festive_season.dart';

// ── Festive palette (brand green + one warm gold) ─────────────────────────────
class FestiveColors {
  FestiveColors._();

  static const pine = Color(0xFF0E5C3A);
  static const pine2 = Color(0xFF0A3F29);
  static const teal = Color(0xFF00A79D);
  static const berry = Color(0xFFD62828);

  /// The single accent: a muted champagne gold, not a saturated yellow.
  static const gold = Color(0xFFD9B36C);
  static const goldLight = Color(0xFFF3E2BC);
  static const frost = Color(0xFFEAF7F2);

  /// Bulb colours for the light strings — a two-tone warm-white string, the
  /// way real fairy lights look. Deliberately not a five-colour rainbow: the
  /// old red/pink/lime set fought the green brand palette.
  static const bulbs = [goldLight, gold];
}

// ── String lights ────────────────────────────────────────────────────────────
class FestiveLightsBar extends StatefulWidget implements PreferredSizeWidget {
  const FestiveLightsBar({
    super.key,
    this.height = 16,
    this.bulbCount = 16,
    this.blink = false,
    this.wireColor,
  });

  final double height;
  final int bulbCount;

  /// Hard on/off blinking, as a real light string. Off by default — the
  /// default is the gentle shimmer, where bulbs only brighten and dim and the
  /// strip never strobes against the content behind it.
  final bool blink;

  /// Colour of the drooping wire; defaults to a dark pine that reads on the
  /// light theme. Pass something brighter when the strip sits on dark chrome.
  final Color? wireColor;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<FestiveLightsBar> createState() => _FestiveLightsBarState();
}

class _FestiveLightsBarState extends State<FestiveLightsBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    // The shimmer breathes slowly; a blinking string cycles faster.
    duration: Duration(milliseconds: widget.blink ? 2600 : 5200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => CustomPaint(
            painter: _LightsPainter(
              t: _ctrl.value,
              bulbCount: widget.bulbCount,
              blink: widget.blink,
              wireColor: widget.wireColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _LightsPainter extends CustomPainter {
  _LightsPainter({
    required this.t,
    required this.bulbCount,
    required this.blink,
    this.wireColor,
  });

  final double t;
  final int bulbCount;
  final bool blink;
  final Color? wireColor;

  /// Blinks per loop of the controller — two, so a bulb cycles every ~1.3s.
  static const int _blinksPerLoop = 2;

  /// Unlit bulbs keep a trace of colour, so the string still reads as a string
  /// instead of flashing holes in itself.
  static const double _offLevel = 0.1;

  /// The shimmer never dims past this, so the strip reads as lit glass rather
  /// than as something switching itself on and off.
  static const double _shimmerFloor = 0.55;

  static double _smooth(double x) => x * x * (3 - 2 * x);

  /// 0 → off, 1 → fully lit, with short ramps so the blink is crisp but never
  /// a hard strobe.
  static double _blinkLevel(double phase) {
    const rise = 0.14, on = 0.4, fall = 0.14;
    if (phase < rise) return _smooth(phase / rise);
    if (phase < rise + on) return 1.0;
    if (phase < rise + on + fall) {
      return 1.0 - _smooth((phase - rise - on) / fall);
    }
    return 0.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = (wireColor ?? const Color(0xFF14432F)).withOpacity(0.38);

    final droop = size.height * 0.5;
    final span = size.width / bulbCount;

    // Scalloped wire: one shallow arc between each pair of bulbs.
    final path = Path()..moveTo(0, 1);
    for (int i = 0; i < bulbCount; i++) {
      path.quadraticBezierTo(span * (i + 0.5), droop + 2, span * (i + 1), 1);
    }
    canvas.drawPath(path, wire);

    final bulb = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < bulbCount; i++) {
      final color = FestiveColors.bulbs[i % FestiveColors.bulbs.length];
      final center = Offset(span * (i + 0.5), droop + 3.2);

      final double glow;
      if (blink) {
        // Alternate bulbs blink in opposite halves of the cycle, with a small
        // per-bulb drift so the string never flashes in one flat block.
        final phase =
            (t * _blinksPerLoop + (i.isEven ? 0.0 : 0.5) + i * 0.035) % 1.0;
        glow = _offLevel + (1 - _offLevel) * _blinkLevel(phase);
      } else {
        // A slow wave travelling along the string — each bulb lags its
        // neighbour, so the strip breathes instead of pulsing in unison.
        final phase = (t + i / bulbCount * 1.6) % 1.0;
        glow =
            _shimmerFloor +
            (1 - _shimmerFloor) * (0.5 + 0.5 * math.sin(phase * 2 * math.pi));
      }

      bulb
        ..color = color.withOpacity(0.22 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(center, 4.2, bulb);

      bulb
        ..maskFilter = null
        ..color = color.withOpacity((0.2 + 0.7 * glow).clamp(0.0, 1.0));
      canvas.drawCircle(center, 2.0, bulb);

      bulb.color = Colors.white.withOpacity(0.4 * glow);
      canvas.drawCircle(center.translate(-0.6, -0.7), 0.7, bulb);
    }
  }

  @override
  bool shouldRepaint(_LightsPainter old) =>
      old.t != t ||
      old.bulbCount != bulbCount ||
      old.blink != blink ||
      old.wireColor != wireColor;
}

// ── Top-of-screen lights (app-wide overlay) ──────────────────────────────────
// Hung from FestiveLayer, so every screen gets the same string across its top
// edge, just below the status bar. Non-interactive — taps pass straight through
// to the app bar underneath.
class FestiveTopLights extends StatelessWidget {
  const FestiveTopLights({
    super.key,
    required this.isDark,
    this.height = 16,
    this.bulbCount = 18,
  });

  final bool isDark;
  final double height;
  final int bulbCount;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: ClipRect(
            child: FestiveLightsBar(
              height: height,
              bulbCount: bulbCount,
              // Pine disappears against dark chrome; frost disappears against
              // light chrome — so the wire follows the theme.
              wireColor: isDark ? FestiveColors.frost : null,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Pine mark ────────────────────────────────────────────────────────────────
// A drawn tree glyph, used in place of the 🎄 emoji: emoji render in the
// platform's own cartoon style and sit badly next to TSL's typography, while
// a stroked path inherits the accent colour and stays crisp at any size.
class FestivePineMark extends StatelessWidget {
  const FestivePineMark({super.key, this.size = 22, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _PineMarkPainter(color: color)),
  );
}

class _PineMarkPainter extends CustomPainter {
  _PineMarkPainter({required this.color});

  final Color color;

  /// Base of each tier, as a fraction of height; the apex sits 0.20 above it,
  /// so the tiers overlap into one layered silhouette.
  static const _tierBases = [0.30, 0.52, 0.74];
  static const _tierHalfWidths = [0.16, 0.26, 0.36];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    for (int i = 0; i < _tierBases.length; i++) {
      final yBase = h * _tierBases[i];
      final yApex = h * (_tierBases[i] - 0.20);
      final hw = w * _tierHalfWidths[i];
      canvas.drawPath(
        Path()
          ..moveTo(w / 2 - hw, yBase)
          ..lineTo(w / 2, yApex)
          ..lineTo(w / 2 + hw, yBase),
        p,
      );
    }

    canvas.drawLine(Offset(w / 2, h * 0.74), Offset(w / 2, h * 0.88), p);
  }

  @override
  bool shouldRepaint(_PineMarkPainter old) => old.color != color;
}

// ── Home screen greeting banner ──────────────────────────────────────────────
// Built in TSL's card language — surface colour, hairline border, soft
// neutral shadow — with gold as the only festive signal, so it sits on the
// home screen's mint/peach gradient instead of fighting it.
class ChristmasBanner extends StatelessWidget {
  const ChristmasBanner({
    super.key,
    required this.isDark,
    required this.isSwahili,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  final bool isDark;
  final bool isSwahili;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final s = FestiveStrings.of(isSwahili);

    final titleColor = isDark ? FestiveColors.frost : FestiveColors.pine2;
    final subColor = isDark
        ? FestiveColors.frost.withOpacity(0.68)
        : FestiveColors.pine.withOpacity(0.72);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF162016), Color(0xFF1C2B1C)]
              : const [Color(0xFFFFFFFF), Color(0xFFF4FBF7)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: FestiveColors.gold.withOpacity(isDark ? 0.34 : 0.42),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.32 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      // Clipped so the light strip can sit flush inside the rounded corners.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // One short string tucked under the top edge — the card's only
            // decoration besides the gold hairline.
            FestiveLightsBar(
              height: 14,
              bulbCount: 9,
              wireColor: isDark ? FestiveColors.frost : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 16, 14),
              child: Row(
                children: [
                  FestivePineMark(size: 26, color: FestiveColors.gold),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.merryChristmas,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.christmasSub,
                          style: TextStyle(
                            fontSize: 11.8,
                            height: 1.3,
                            color: subColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
