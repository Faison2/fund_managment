// lib/features/festive/festive_widgets.dart
//
// The in-layout Christmas decorations: the hat that sits on the logo, the
// greeting banner on the home screen, and the once-a-season greeting dialog
// shown after signing in. All plain widgets — the date gating lives in
// FestiveSeason, and callers only build them while
// FestiveSeason.decorationsOn() is true.
//
// Design note: the decorations stay inside TSL's own palette — brand green
// plus a single warm gold. A finance app can read as festive without reading
// as a toy shop.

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
}

// ── Santa hat ────────────────────────────────────────────────────────────────
// Drawn rather than shipped as an image so it inherits the logo's size, stays
// crisp on every screen density, and needs no new asset. FestiveLogo hangs it
// off the top-left of whatever it wraps, tilted like a real hat sitting on a
// head, and only while the season is open.
class FestiveSantaHat extends StatelessWidget {
  const FestiveSantaHat({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * 0.82,
        child: CustomPaint(painter: _SantaHatPainter()),
      );
}

class _SantaHatPainter extends CustomPainter {
  static const _red = Color(0xFFC62828);
  static const _redDark = Color(0xFF8E1F1F);
  static const _white = Color(0xFFFAFAFA);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..isAntiAlias = true;

    // Cone rises from the left of the brim and flops down to the right, so
    // the pompom hangs clear of whatever the hat is sitting on.
    final cone = Path()
      ..moveTo(w * 0.06, h * 0.68)
      ..cubicTo(w * 0.10, h * 0.26, w * 0.34, h * 0.02, w * 0.60, h * 0.14)
      ..cubicTo(w * 0.80, h * 0.23, w * 0.84, h * 0.40, w * 0.70, h * 0.50)
      ..cubicTo(w * 0.54, h * 0.59, w * 0.34, h * 0.62, w * 0.62, h * 0.68)
      ..close();
    p.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_red, _redDark],
    ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(cone, p);
    p.shader = null;

    // Brim: sits under the cone only — not a bar across the whole logo.
    p.color = _white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.62, w * 0.70, h * 0.26),
        Radius.circular(h * 0.13),
      ),
      p,
    );

    // Pompom at the flopped tip.
    canvas.drawCircle(Offset(w * 0.76, h * 0.46), h * 0.15, p);
  }

  @override
  bool shouldRepaint(_SantaHatPainter old) => false;
}

// ── Logo wearing the hat ─────────────────────────────────────────────────────
// Wrap any logo with this. Outside 1 Dec - 3 Jan it returns the logo
// untouched, so call sites need no date checks of their own.
class FestiveLogo extends StatelessWidget {
  const FestiveLogo({
    super.key,
    required this.child,
    this.hatScale = 0.46,
    this.alignment = const Alignment(-1.02, -1.18),
  });

  final Widget child;

  /// Hat width as a fraction of the logo's width.
  final double hatScale;

  /// Where the hat sits relative to the logo box.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (!FestiveSeason.decorationsOn()) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Fall back to a sane size when the logo is laid out unbounded.
        final base = constraints.hasBoundedWidth ? constraints.maxWidth : 96.0;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            child,
            Align(
              alignment: alignment,
              child: Transform.rotate(
                angle: -0.28,
                child: FestiveSantaHat(size: base * hatScale),
              ),
            ),
          ],
        );
      },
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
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

// ── Login greeting dialog ────────────────────────────────────────────────────
// Shown once per season, the first time the user reaches the dashboard after
// signing in. The "seen" gate lives in FestiveSeason so the dialog itself
// stays a plain widget.
class ChristmasGreetingDialog extends StatelessWidget {
  const ChristmasGreetingDialog({
    super.key,
    required this.isDark,
    required this.isSwahili,
  });

  final bool isDark;
  final bool isSwahili;

  /// Shows the greeting if the season is open and it has not been seen yet,
  /// then records that it has. Safe to call on every dashboard load.
  static Future<void> maybeShow(
    BuildContext context, {
    required bool isDark,
    required bool isSwahili,
  }) async {
    if (!FestiveSeason.decorationsOn()) return;
    if (await FestiveSeason.greetingAlreadyShown()) return;
    await FestiveSeason.markGreetingShown();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (_) =>
          ChristmasGreetingDialog(isDark: isDark, isSwahili: isSwahili),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = FestiveStrings.of(isSwahili);
    final titleColor = isDark ? FestiveColors.frost : FestiveColors.pine2;
    final bodyColor = isDark
        ? FestiveColors.frost.withOpacity(0.72)
        : FestiveColors.pine.withOpacity(0.78);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF162016), Color(0xFF1C2B1C)]
                : const [Color(0xFFFFFFFF), Color(0xFFF4FBF7)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: FestiveColors.gold.withOpacity(isDark ? 0.34 : 0.45),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.45 : 0.18),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FestivePineMark(size: 52, color: FestiveColors.gold),
            const SizedBox(height: 16),
            Text(
              s.greetingTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: titleColor,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.greetingBody,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.45, color: bodyColor),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: FestiveColors.pine,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  s.greetingDismiss,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
