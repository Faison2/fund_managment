// lib/features/festive/festive_layer.dart
//
// Mounted once from MaterialApp.builder, so every screen inherits the season:
//   • snowfall while the Christmas window is open (1 Dec → 3 Jan)
//   • blinking string lights across the top of every screen, same window
//   • the fireworks greeting on 1 January, once per day
//
// It re-checks the clock every minute, so the decorations switch themselves
// off at midnight on 4 January even if the app is left open.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../provider/locale_provider.dart';
import '../../provider/theme_provider.dart';
import 'festive_season.dart';
import 'festive_widgets.dart';
import 'fireworks.dart';
import 'snowfall.dart';

class FestiveLayer extends StatefulWidget {
  const FestiveLayer({super.key, required this.child});

  final Widget child;

  @override
  State<FestiveLayer> createState() => _FestiveLayerState();
}

class _FestiveLayerState extends State<FestiveLayer> {
  Timer? _clock;
  bool _decorations = FestiveSeason.decorationsOn();
  bool _isNewYear = FestiveSeason.isNewYearsDay();
  bool _showFireworks = false;

  @override
  void initState() {
    super.initState();
    _maybeCelebrate();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => _recheck());
  }

  void _recheck() {
    final decorations = FestiveSeason.decorationsOn();
    final newYear = FestiveSeason.isNewYearsDay();

    if (decorations != _decorations || newYear != _isNewYear) {
      setState(() {
        _decorations = decorations;
        _isNewYear = newYear;
      });
    }
    // Rolled into 1 January while the app was open — fire the show.
    if (newYear) _maybeCelebrate();
  }

  Future<void> _maybeCelebrate() async {
    if (_showFireworks || !FestiveSeason.isNewYearsDay()) return;
    if (await FestiveSeason.fireworksAlreadyShown()) return;
    await FestiveSeason.markFireworksShown();
    if (mounted) setState(() => _showFireworks = true);
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Nothing festive left to draw — hand the app straight through.
    if (!_decorations && !_showFireworks) return widget.child;

    final isDark = context.watch<ThemeProvider>().isDark;
    final s = FestiveStrings.of(context.watch<LocaleProvider>().isSwahili);

    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_decorations) ...[
            Positioned.fill(child: SnowfallOverlay(isDark: isDark)),
            // Strung across the top edge, above the snow so the bulbs stay
            // crisp, and below the fireworks so the greeting owns the screen.
            Positioned.fill(child: FestiveTopLights(isDark: isDark)),
          ],
          if (_showFireworks)
            Positioned.fill(
              child: FireworksCelebration(
                title: s.happyNewYear,
                subtitle: s.newYearSub,
                tapToClose: s.tapToClose,
                year: FestiveSeason.greetedYear(),
                onDismiss: () => setState(() => _showFireworks = false),
              ),
            ),
        ],
      ),
    );
  }
}
