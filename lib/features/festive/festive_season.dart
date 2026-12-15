// lib/features/festive/festive_season.dart
//
// Single source of truth for *when* the festive decorations are allowed on
// screen. Everything festive in the app asks this class first, so the whole
// seasonal theme switches itself on and off without anyone shipping a build.

import 'package:shared_preferences/shared_preferences.dart';

class FestiveSeason {
  FestiveSeason._();

  /// Set to true to preview the decorations and the fireworks outside the real
  /// window (useful for demos / QA). Must be false in anything you ship.
  static bool debugPreview = false;

  // ── Window ────────────────────────────────────────────────────────────────
  // Decorations appear at 00:00 on 1 December and are gone the instant
  // 3 January ends — nothing festive renders on 4 January or later.
  static const int _startMonth = 12;
  static const int _startDay = 1;
  static const int _endMonth = 1;
  static const int _endDay = 3;

  /// True while the Christmas decorations (snow, garland, banner) should show.
  static bool decorationsOn([DateTime? at]) {
    if (debugPreview) return true;
    final d = at ?? DateTime.now();
    if (d.month == _startMonth) return d.day >= _startDay;
    if (d.month == _endMonth) return d.day <= _endDay;
    return false;
  }

  /// True only on 1 January — the day the fireworks greeting pops up.
  static bool isNewYearsDay([DateTime? at]) {
    if (debugPreview) return true;
    final d = at ?? DateTime.now();
    return d.month == 1 && d.day == 1;
  }

  /// The year being wished in: in December we greet the year about to start.
  static int greetedYear([DateTime? at]) {
    final d = at ?? DateTime.now();
    return d.month == 12 ? d.year + 1 : d.year;
  }

  // ── Fireworks "seen" gate ─────────────────────────────────────────────────
  // The greeting is a celebration, not a nag: it plays once per calendar day.
  static const String _prefKey = 'festive_fireworks_shown_on';

  static String _stamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Future<bool> fireworksAlreadyShown([DateTime? at]) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey) == _stamp(at ?? DateTime.now());
  }

  static Future<void> markFireworksShown([DateTime? at]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, _stamp(at ?? DateTime.now()));
  }

  /// Clears the gate so the greeting can be replayed (handy while testing).
  static Future<void> resetFireworks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}

// ── Localised festive copy ───────────────────────────────────────────────────
class FestiveStrings {
  final String merryChristmas,
      christmasSub,
      happyNewYear,
      newYearSub,
      tapToClose;
  const FestiveStrings({
    required this.merryChristmas,
    required this.christmasSub,
    required this.happyNewYear,
    required this.newYearSub,
    required this.tapToClose,
  });

  static const en = FestiveStrings(
    merryChristmas: 'Merry Christmas',
    christmasSub: 'Season’s greetings from all of us at TSL',
    happyNewYear: 'Happy New Year',
    newYearSub: 'Here’s to a prosperous year of investing',
    tapToClose: 'Tap anywhere to continue',
  );

  static const sw = FestiveStrings(
    merryChristmas: 'Krismasi Njema',
    christmasSub: 'Salamu za sikukuu kutoka kwetu sote TSL',
    happyNewYear: 'Heri ya Mwaka Mpya',
    newYearSub: 'Tunakutakia mwaka wa mafanikio katika uwekezaji',
    tapToClose: 'Gusa mahali popote kuendelea',
  );

  static FestiveStrings of(bool isSwahili) => isSwahili ? sw : en;
}
