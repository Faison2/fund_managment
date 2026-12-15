// lib/features/festive/snowfall.dart
//
// A sparse, non-interactive snowfall drawn over the whole app — enough to
// read as weather behind the content, never enough to compete with it.
// Positions are derived from one repeating controller, so it is a single
// RepaintBoundary redrawing a couple of dozen circles — no per-flake widgets
// or timers.

import 'dart:math' as math;
import 'package:flutter/material.dart';

class SnowfallOverlay extends StatefulWidget {
  const SnowfallOverlay({super.key, this.flakeCount = 26, this.isDark = false});

  final int flakeCount;
  final bool isDark;

  @override
  State<SnowfallOverlay> createState() => _SnowfallOverlayState();
}

class _SnowfallOverlayState extends State<SnowfallOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  late final List<_Flake> _flakes = _buildFlakes(widget.flakeCount);

  List<_Flake> _buildFlakes(int count) {
    final rnd = math.Random(20251225); // fixed seed → stable across rebuilds
    return List.generate(count, (_) {
      return _Flake(
        x: rnd.nextDouble(),
        phase: rnd.nextDouble(),
        speed: 0.12 + rnd.nextDouble() * 0.38, // screens per cycle
        radius: 0.9 + rnd.nextDouble() * 1.7,
        drift: 0.015 + rnd.nextDouble() * 0.05,
        swayRate: 0.6 + rnd.nextDouble() * 2.2,
        opacity: 0.22 + rnd.nextDouble() * 0.36,
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => CustomPaint(
            painter: _SnowPainter(
              flakes: _flakes,
              t: _ctrl.value,
              isDark: widget.isDark,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Flake {
  const _Flake({
    required this.x,
    required this.phase,
    required this.speed,
    required this.radius,
    required this.drift,
    required this.swayRate,
    required this.opacity,
  });

  final double x, phase, speed, radius, drift, swayRate, opacity;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter({required this.flakes, required this.t, required this.isDark});

  final List<_Flake> flakes;
  final double t;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    // Snow reads as pure white on the dark theme and as a cooler white on the
    // mint/peach light theme, where straight white can disappear.
    final base = isDark ? Colors.white : const Color(0xFFF4FBFF);

    for (final f in flakes) {
      // Vertical loop: each flake owns its own phase so nothing marches in step.
      final progress = (f.phase + t * f.speed * 8) % 1.0;
      final y = progress * (size.height + 40) - 20;

      // Gentle horizontal sway.
      final sway = math.sin((t * f.swayRate * 2 * math.pi) + f.phase * 6.28);
      final x = (f.x + sway * f.drift) * size.width;

      // Fade in at the top and out at the bottom so flakes never pop.
      final edgeFade = progress < 0.08
          ? progress / 0.08
          : progress > 0.92
          ? (1 - progress) / 0.08
          : 1.0;

      // Light theme already has a pale mint/peach background, so the same
      // flake needs holding back there or it turns into visual noise.
      paint.color = base.withOpacity(
        (f.opacity * edgeFade * (isDark ? 1.0 : 0.72)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(Offset(x, y), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) =>
      old.t != t || old.isDark != isDark || old.flakes != flakes;
}
