// lib/features/festive/fireworks.dart
//
// The 1 January greeting: a full-screen fireworks show with a "Happy New Year"
// title. Rendered as an in-tree overlay (not a route/dialog) so it can be
// mounted above the whole app from MaterialApp.builder, where no Navigator is
// available yet.

import 'dart:math' as math;
import 'package:flutter/material.dart';

class FireworksCelebration extends StatefulWidget {
  const FireworksCelebration({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tapToClose,
    required this.year,
    required this.onDismiss,
    this.autoDismissAfter = const Duration(seconds: 12),
  });

  final String title;
  final String subtitle;
  final String tapToClose;
  final int year;
  final VoidCallback onDismiss;
  final Duration autoDismissAfter;

  @override
  State<FireworksCelebration> createState() => _FireworksCelebrationState();
}

class _FireworksCelebrationState extends State<FireworksCelebration>
    with TickerProviderStateMixin {
  static const double _loopSeconds = 6.0;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6000),
  )..repeat();

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _enter,
    curve: Curves.easeOut,
  );
  late final Animation<double> _pop = CurvedAnimation(
    parent: _enter,
    curve: Curves.elasticOut,
  );

  late final List<_Burst> _bursts = _buildBursts();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    // Auto-dismiss so the greeting never blocks someone trying to use the app.
    Future<void>.delayed(widget.autoDismissAfter, () {
      if (mounted) _dismiss();
    });
  }

  List<_Burst> _buildBursts() {
    final rnd = math.Random(20270101);
    const palette = [
      Color(0xFFFFD54F), // gold
      Color(0xFFFF5252), // red
      Color(0xFF00E5C8), // teal (brand)
      Color(0xFFFFFFFF), // white
      Color(0xFFFF4FD8), // magenta
      Color(0xFF69F0AE), // green
      Color(0xFF64B5F6), // blue
    ];

    // The first two bursts fire immediately — the show opens with a pop.
    final starts = <double>[0.0, 0.35];
    for (int i = 0; i < 9; i++) {
      starts.add(0.9 + i * 0.42 + rnd.nextDouble() * 0.3);
    }

    return [
      for (final t0 in starts.where((t) => t < _loopSeconds - 2.0))
        _Burst(
          t0: t0,
          center: Offset(
            0.12 + rnd.nextDouble() * 0.76,
            0.10 + rnd.nextDouble() * 0.42,
          ),
          color: palette[rnd.nextInt(palette.length)],
          particles: 26 + rnd.nextInt(16),
          maxRadius: 0.16 + rnd.nextDouble() * 0.14,
          spin: rnd.nextDouble() * math.pi,
        ),
    ];
  }

  void _dismiss() {
    if (_closing) return;
    _closing = true;
    _enter.reverse().whenComplete(() {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _loop.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _dismiss,
      child: AnimatedBuilder(
        animation: _enter,
        builder: (context, _) => Opacity(
          opacity: _fade.value.clamp(0.0, 1.0),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Night-sky scrim.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.35),
                    radius: 1.1,
                    colors: [Color(0xE6102418), Color(0xF2040A06)],
                  ),
                ),
              ),

              // The show itself.
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (_, __) => CustomPaint(
                    painter: _FireworksPainter(
                      bursts: _bursts,
                      seconds: _loop.value * _loopSeconds,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),

              // Greeting.
              Center(
                child: Transform.scale(
                  scale: 0.72 + 0.28 * _pop.value.clamp(0.0, 1.4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🎉', style: TextStyle(fontSize: 46)),
                        const SizedBox(height: 14),
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: textScale.scale(34),
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                            shadows: const [
                              Shadow(color: Color(0xCCFFD54F), blurRadius: 24),
                              Shadow(color: Color(0x8000E5C8), blurRadius: 44),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.year}',
                          style: TextStyle(
                            fontSize: textScale.scale(52),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                            foreground: Paint()
                              ..shader =
                                  const LinearGradient(
                                    colors: [
                                      Color(0xFFFFE082),
                                      Color(0xFFFFFFFF),
                                      Color(0xFF00E5C8),
                                    ],
                                  ).createShader(
                                    const Rect.fromLTWH(0, 0, 320, 70),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: textScale.scale(14.5),
                            height: 1.4,
                            color: Colors.white.withOpacity(0.86),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Dismiss hint.
              Positioned(
                left: 0,
                right: 0,
                bottom: 42,
                child: Text(
                  widget.tapToClose,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: textScale.scale(12.5),
                    color: Colors.white.withOpacity(0.6),
                    letterSpacing: 0.3,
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

// ── Burst model ──────────────────────────────────────────────────────────────
class _Burst {
  const _Burst({
    required this.t0,
    required this.center,
    required this.color,
    required this.particles,
    required this.maxRadius,
    required this.spin,
  });

  /// Seconds into the loop at which the rocket launches.
  final double t0;

  /// Explosion point, normalised to the canvas.
  final Offset center;

  final Color color;
  final int particles;

  /// Peak particle distance, as a fraction of the canvas's shorter side.
  final double maxRadius;
  final double spin;

  static const double rise = 0.55; // seconds of rocket climb
  static const double bloom = 1.75; // seconds of explosion
  double get end => t0 + rise + bloom;
}

// ── Painter ──────────────────────────────────────────────────────────────────
class _FireworksPainter extends CustomPainter {
  _FireworksPainter({required this.bursts, required this.seconds});

  final List<_Burst> bursts;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final dot = Paint()..style = PaintingStyle.fill;
    final trail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final b in bursts) {
      final age = seconds - b.t0;
      if (age < 0 || age > _Burst.bloom + _Burst.rise) continue;

      final target = Offset(
        b.center.dx * size.width,
        b.center.dy * size.height,
      );

      // ── Rocket climbing ──
      if (age < _Burst.rise) {
        final p = Curves.easeOut.transform(age / _Burst.rise);
        final y = size.height * 1.02 + (target.dy - size.height * 1.02) * p;
        final x = target.dx + (1 - p) * 0.02 * size.width;

        trail
          ..color = b.color.withOpacity(0.55 * (0.4 + p))
          ..strokeWidth = 2.2;
        canvas.drawLine(Offset(x, y + unit * 0.05), Offset(x, y), trail);

        dot.color = Colors.white.withOpacity(0.9);
        canvas.drawCircle(Offset(x, y), 2.4, dot);
        continue;
      }

      // ── Explosion ──
      final life = ((age - _Burst.rise) / _Burst.bloom).clamp(0.0, 1.0);

      // Ignition flash.
      if (life < 0.22) {
        final flash = 1 - life / 0.22;
        dot
          ..color = Colors.white.withOpacity(0.55 * flash)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 18 * flash + 4);
        canvas.drawCircle(target, unit * 0.045 * (0.4 + flash), dot);
        dot.maskFilter = null;
      }

      // Particles fly out fast, then coast while gravity pulls them down.
      final spread =
          unit * b.maxRadius * (1 - math.pow(1 - life, 2.6) as double);
      final gravity = unit * 0.26 * life * life;
      final opacity = (1 - life * life) * 0.95;
      final radius = 2.6 * (1 - life * 0.55);

      for (int i = 0; i < b.particles; i++) {
        // Deterministic per-particle jitter — a perfectly even ring reads as a
        // dotted circle rather than an explosion.
        final hash = math.sin(i * 12.9898 + b.spin * 78.233) * 43758.5453;
        final jitter = hash - hash.floorToDouble(); // 0..1

        final angle =
            b.spin + (i / b.particles) * 2 * math.pi + (jitter - 0.5) * 0.18;
        // Two interleaved rings, each particle a little fast or slow.
        final ring = (i.isEven ? 1.0 : 0.66) * (0.78 + jitter * 0.32);

        final pos = Offset(
          target.dx + math.cos(angle) * spread * ring,
          target.dy + math.sin(angle) * spread * ring + gravity,
        );

        trail
          ..color = b.color.withOpacity(opacity * 0.35)
          ..strokeWidth = radius * 0.9;
        canvas.drawLine(
          Offset(
            target.dx + math.cos(angle) * spread * ring * 0.86,
            target.dy + math.sin(angle) * spread * ring * 0.86 + gravity * 0.86,
          ),
          pos,
          trail,
        );

        dot.color = (i % 5 == 0 ? Colors.white : b.color).withOpacity(
          opacity.clamp(0.0, 1.0),
        );
        canvas.drawCircle(pos, radius * (0.7 + jitter * 0.6), dot);
      }
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter old) => old.seconds != seconds;
}
