import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tsl/constants/secure_storage.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TSL BRAND PALETTE  (official colors only — matches Buy Shares page)
// ─────────────────────────────────────────────────────────────────────────────
class _C {
  static const Color blue  = Color(0xFF329AD6);
  static const Color teal  = Color(0xFF00A79D);
  static const Color grey  = Color(0xFF939598);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF231F20);

  // Status colors
  static const Color green = Color(0xFF34C759);
  static const Color red   = Color(0xFFFF3B30);
  static const Color gold  = Color(0xFFF5A623);
}

// ─────────────────────────────────────────────────────────────────────────────
// HOLDING MODEL  (from GetInvestorHoldings — what the user actually owns)
// ─────────────────────────────────────────────────────────────────────────────
class _Holding {
  final String securityId;
  final String securityName;
  final String brokerName;
  final String brokerReference;
  final int    freeBalance;
  final int    pledgedBalance;
  final int    totalBalance;

  const _Holding({
    required this.securityId,
    required this.securityName,
    required this.brokerName,
    required this.brokerReference,
    required this.freeBalance,
    required this.pledgedBalance,
    required this.totalBalance,
  });

  factory _Holding.fromJson(Map<String, dynamic> j) => _Holding(
    securityId:      (j['securityId']   as String? ?? '').trim(),
    securityName:    (j['securityName'] as String? ?? '').trim(),
    brokerName:      j['brokerName']      as String? ?? '',
    brokerReference: j['brokerReference'] as String? ?? '',
    freeBalance:     (j['freeBalance']    as num?)?.toInt() ?? 0,
    pledgedBalance:  (j['pledgedBalance'] as num?)?.toInt() ?? 0,
    totalBalance:    (j['totalBalance']   as num?)?.toInt() ?? 0,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// HOLDINGS API
// ─────────────────────────────────────────────────────────────────────────────
class _HoldingsApi {
  static const _url = 'https://portaluat.tsl.co.tz/DSEAPI/Home/GetInvestorHoldings';

  static Future<List<_Holding>> fetch() async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.postUrl(Uri.parse(_url));
      request.headers
        ..set('Accept',       'application/json')
        ..set('Content-Type', 'application/json')
        ..set('User-Agent',   'DSEApp/1.0 (Flutter; Dart)');
      request.write(jsonEncode({'nidaNumber': nida}));

      final response = await request.close();
      final body     = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final json = jsonDecode(body) as Map<String, dynamic>;
      if ((json['code'] as int) != 9000) {
        throw Exception('API error: ${json['message']}');
      }

      final data = (json['data'] as List<dynamic>).cast<Map<String, dynamic>>();
      return data.map(_Holding.fromJson).toList();
    } finally {
      client.close();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECURITY MODEL  (from GetMarketWatch — used only to resolve the ref/price
// for securities the user actually holds)
// ─────────────────────────────────────────────────────────────────────────────
class _Security {
  final String securityId;
  final String name;
  final String ref;
  final double marketPrice;

  const _Security({
    required this.securityId,
    required this.name,
    required this.ref,
    required this.marketPrice,
  });

  factory _Security.fromJson(Map<String, dynamic> j) => _Security(
    securityId:  (j['securityId']   as String? ?? '').trim(),
    name:        (j['securityName'] as String).trim(),
    ref:         (j['securityRef']  as String).trim(),
    marketPrice: (j['marketPrice']  as num).toDouble(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// MARKET WATCH API
// ─────────────────────────────────────────────────────────────────────────────
class _MarketWatchApi {
  static const _url = 'https://portaluat.tsl.co.tz/DSEAPI/Home/GetMarketWatch';

  static Future<List<_Security>> fetch() async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.postUrl(Uri.parse(_url));
      request.headers
        ..set('Accept',       'application/json')
        ..set('Content-Type', 'application/json')
        ..set('User-Agent',   'DSEApp/1.0 (Flutter; Dart)');
      request.write(jsonEncode({'nidaNumber': nida, 'signature': ''}));

      final response = await request.close();
      final body     = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final json = jsonDecode(body) as Map<String, dynamic>;
      if ((json['code'] as int) != 9000) {
        throw Exception('API error: ${json['message']}');
      }

      final data = (json['data'] as List<dynamic>).cast<Map<String, dynamic>>();
      return data.map(_Security.fromJson).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    } finally {
      client.close();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SELLABLE SECURITY  (a holding merged with its live ref + price from market watch)
// ─────────────────────────────────────────────────────────────────────────────
class _SellableSecurity {
  final String name;
  final String ref;         // securityRef UUID — required by the sell API
  final double marketPrice;
  final int    maxShares;   // totalBalance — the most this user can sell

  const _SellableSecurity({
    required this.name,
    required this.ref,
    required this.marketPrice,
    required this.maxShares,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// SELL API
// ─────────────────────────────────────────────────────────────────────────────
class _SellApi {
  static const _url = 'https://portaluat.tsl.co.tz/DSEAPI/Home/SellShares';

  static Future<Map<String, dynamic>> sellShares({
    required String securityReference,
    required double price,
    required int    shares,
  }) async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.postUrl(Uri.parse(_url));
      request.headers
        ..set('Accept',       'application/json')
        ..set('Content-Type', 'application/json')
        ..set('User-Agent',   'DSEApp/1.0 (Flutter; Dart)');

      request.write(jsonEncode({
        'nidaNumber':        nida,
        'price':             price,
        'securityReference': securityReference, // ← sends securityRef UUID
        'shares':            shares,
        'signature':         '',
      }));

      final response = await request.close();
      final body     = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────────────────────
String _fmtMoney(double v) {
  if (v >= 1e9)  return 'TZS ${(v / 1e9).toStringAsFixed(2)}B';
  if (v >= 1e6)  return 'TZS ${(v / 1e6).toStringAsFixed(2)}M';
  if (v >= 1000) return 'TZS ${(v / 1000).toStringAsFixed(1)}K';
  return 'TZS ${v.toStringAsFixed(0)}';
}

/// Snaps a raw share count to the nearest positive multiple of 10 (min 10),
/// then caps it at [max] (the holding's totalBalance) if provided. If [max]
/// itself isn't a multiple of 10, selling the full [max] is still allowed —
/// the cap always wins over the rounding rule.
int _snapToMultipleOf10(int raw, {int? max}) {
  int snapped;
  if (raw <= 0) {
    snapped = 10;
  } else {
    snapped = (raw / 10).round() * 10;
    if (snapped < 10) snapped = 10;
  }
  if (max != null && max > 0 && snapped > max) snapped = max;
  return snapped;
}

// ─────────────────────────────────────────────────────────────────────────────
// SELL SHARES PAGE
// ─────────────────────────────────────────────────────────────────────────────
class SellSharesPage extends StatefulWidget {
  const SellSharesPage({Key? key}) : super(key: key);

  @override
  State<SellSharesPage> createState() => _SellSharesPageState();
}

class _SellSharesPageState extends State<SellSharesPage>
    with SingleTickerProviderStateMixin {

  // ── Sellable securities (holdings merged with market watch ref/price) ─────
  List<_SellableSecurity> _sellable          = [];
  bool                    _loadingSecurities = true;
  String?                 _securitiesError;

  // ── Selected security ─────────────────────────────────────────────────────
  _SellableSecurity? _selected;

  // ── Price controller (auto-filled from market price) ──────────────────────
  late TextEditingController _priceCtrl;

  // ── Shares (typed directly, snapped to multiples of 10, capped at holding) ─
  int _shares = 10;
  late TextEditingController _sharesCtrl;
  late FocusNode _sharesFocus;

  // ── Submit state ──────────────────────────────────────────────────────────
  bool    _loading = false;
  String? _error;
  String? _success;

  // ── Animation ─────────────────────────────────────────────────────────────
  late AnimationController _animCtrl;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController();

    _sharesCtrl = TextEditingController(text: '$_shares');
    _sharesFocus = FocusNode();
    _sharesFocus.addListener(() {
      // Snap to nearest multiple of 10 (capped at holding) when field loses focus.
      if (!_sharesFocus.hasFocus) _commitShares(_sharesCtrl.text);
    });

    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _fade  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    _loadSecurities();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _sharesCtrl.dispose();
    _sharesFocus.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Fetch holdings + market watch, then merge into a sellable list ────────
  // Only securities the user actually holds (totalBalance > 0) are shown, and
  // each one's max sell quantity is capped at its totalBalance.
  Future<void> _loadSecurities() async {
    setState(() { _loadingSecurities = true; _securitiesError = null; });
    try {
      final results = await Future.wait([
        _HoldingsApi.fetch(),
        _MarketWatchApi.fetch(),
      ]);
      final holdings = results[0] as List<_Holding>;
      final market   = results[1] as List<_Security>;

      final list = <_SellableSecurity>[];
      for (final h in holdings) {
        if (h.totalBalance <= 0) continue; // nothing to sell

        // Match by securityId first (most reliable), fall back to name.
        _Security? m;
        for (final s in market) {
          if (h.securityId.isNotEmpty &&
              s.securityId.toUpperCase() == h.securityId.toUpperCase()) {
            m = s;
            break;
          }
        }
        if (m == null) {
          for (final s in market) {
            if (s.name.toUpperCase() == h.securityName.toUpperCase()) {
              m = s;
              break;
            }
          }
        }

        if (m == null) continue; // can't resolve a securityRef — skip it

        list.add(_SellableSecurity(
          name:        h.securityName,
          ref:         m.ref,
          marketPrice: m.marketPrice,
          maxShares:   h.totalBalance,
        ));
      }
      list.sort((a, b) => a.name.compareTo(b.name));

      setState(() { _sellable = list; _loadingSecurities = false; });
    } catch (e) {
      setState(() { _loadingSecurities = false; _securitiesError = e.toString(); });
    }
  }

  // ── When user picks a security ────────────────────────────────────────────
  void _onSecuritySelected(_SellableSecurity s) {
    setState(() {
      _selected       = s;
      _priceCtrl.text = s.marketPrice.toStringAsFixed(2);
      _error   = null;
      _success = null;

      // Re-clamp whatever shares value is currently set to this holding's cap.
      final snapped = _snapToMultipleOf10(_shares, max: s.maxShares);
      _shares = snapped;
      _sharesCtrl.text = '$snapped';
    });
  }

  // ── Shares: live typing (no snapping yet, so the user isn't fought while typing) ──
  void _onSharesTyped(String v) {
    final parsed = int.tryParse(v);
    if (parsed != null) setState(() => _shares = parsed);
  }

  // ── Shares: commit + snap to nearest multiple of 10, capped at the holding ─
  void _commitShares(String v) {
    final parsed  = int.tryParse(v) ?? _shares;
    final snapped = _snapToMultipleOf10(parsed, max: _selected?.maxShares);
    setState(() {
      _shares = snapped;
      _sharesCtrl.text = '$snapped';
      _sharesCtrl.selection =
          TextSelection.collapsed(offset: _sharesCtrl.text.length);
    });
  }

  // ── Step buttons (+/- 10, capped at the holding's totalBalance) ───────────
  void _stepShares(int delta) {
    final next = _snapToMultipleOf10(_shares + delta, max: _selected?.maxShares);
    setState(() {
      _shares = next;
      _sharesCtrl.text = '$next';
      _sharesCtrl.selection =
          TextSelection.collapsed(offset: _sharesCtrl.text.length);
    });
  }

  // ── Computed total ────────────────────────────────────────────────────────
  double get _total {
    final p = double.tryParse(_priceCtrl.text) ?? 0;
    return p * _shares;
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    // Make sure whatever was last typed is committed/snapped before submitting.
    _commitShares(_sharesCtrl.text);

    if (_selected == null) {
      setState(() => _error = 'Please select a security.');
      return;
    }
    final price = double.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      setState(() => _error = 'Please enter a valid price.');
      return;
    }
    if (_shares <= 0 || _shares % 10 != 0) {
      setState(() => _error = 'Shares must be a positive multiple of 10.');
      return;
    }
    if (_shares > _selected!.maxShares) {
      setState(() => _error =
      'You only hold ${_selected!.maxShares} shares of ${_selected!.name}.');
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() { _loading = true; _error = null; _success = null; });

    try {
      final result = await _SellApi.sellShares(
        securityReference: _selected!.ref, // ← UUID, not name
        price:  price,
        shares: _shares,
      );

      final code    = result['code'] as int?;
      final message = result['message'] as String? ?? 'Order placed.';

      setState(() {
        _loading = false;
        if (code == 9000) {
          _success = message;
        } else {
          _error = message;
        }
      });
      if (code == 9000) HapticFeedback.mediumImpact();
    } catch (e) {
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F7),
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [

              // ── App Bar ──────────────────────────────────────────────────
              SliverAppBar(
                backgroundColor: const Color(0xFFF5F6F7),
                pinned: true,
                elevation: 0,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _C.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.grey.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 14, color: _C.black),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Row(children: [
                  Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: _C.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.red.withOpacity(0.35)),
                    ),
                    child: const Icon(Icons.trending_down_rounded,
                        color: _C.red, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Sell Shares',
                        style: TextStyle(color: _C.black, fontSize: 17,
                            fontWeight: FontWeight.w900, letterSpacing: -0.3)),
                    Text('DSE — Dar es Salaam Stock Exchange',
                        style: TextStyle(color: _C.grey, fontSize: 9)),
                  ]),
                ]),
                actions: [
                  // Refresh holdings button
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _C.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _C.grey.withOpacity(0.3)),
                      ),
                      child: const Icon(Icons.refresh_rounded, size: 14, color: _C.blue),
                    ),
                    onPressed: _loadingSecurities ? null : _loadSecurities,
                  ),
                ],
              ),

              // ── Body ──────────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // ── Hero banner ────────────────────────────────────
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _C.red.withOpacity(0.15),
                              _C.red.withOpacity(0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _C.red.withOpacity(0.22)),
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(
                                _selected != null ? _selected!.name : 'SELL ORDER',
                                style: const TextStyle(
                                    color: _C.red, fontSize: 22,
                                    fontWeight: FontWeight.w900, letterSpacing: -0.8),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selected != null
                                    ? 'At TZS ${_priceCtrl.text} per share • ${_selected!.maxShares} available'
                                    : 'Select a security below',
                                style: TextStyle(color: _C.grey, fontSize: 12),
                              ),
                            ]),
                          ),
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                              color: _C.red.withOpacity(0.12),
                              shape: BoxShape.circle,
                              border: Border.all(color: _C.red.withOpacity(0.28)),
                            ),
                            child: const Icon(Icons.arrow_downward_rounded,
                                color: _C.red, size: 26),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 24),

                      // ── Security dropdown (from holdings only) ─────────
                      const _SectionLabel(label: 'Security (from your holdings)'),
                      const SizedBox(height: 8),
                      _SecurityDropdown(
                        securities: _sellable,
                        selected:   _selected,
                        loading:    _loadingSecurities,
                        error:      _securitiesError,
                        color:      _C.red,
                        onChanged:  _onSecuritySelected,
                        onRetry:    _loadSecurities,
                      ),
                      const SizedBox(height: 16),

                      // ── Price (auto-filled, still editable) ────────────
                      const _SectionLabel(label: 'Price per Share (TZS)'),
                      const SizedBox(height: 8),
                      _PriceInput(
                        controller: _priceCtrl,
                        color:      _C.red,
                        onChanged:  (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),

                      // ── Shares — typeable, snapped to multiples of 10 ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _SectionLabel(label: 'Number of Shares (multiples of 10)'),
                          if (_selected != null)
                            Text('Max ${_selected!.maxShares}',
                                style: TextStyle(color: _C.grey, fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _SharesInput(
                        controller: _sharesCtrl,
                        focusNode:  _sharesFocus,
                        color:      _C.red,
                        onTyped:    _onSharesTyped,
                        onSubmitted: _commitShares,
                        onStep:     _stepShares,
                      ),
                      const SizedBox(height: 24),

                      // ── Total card ─────────────────────────────────────
                      _TotalCard(
                        total:  _total,
                        shares: _shares,
                        color:  _C.red,
                        label:  'Estimated Sell Total',
                      ),
                      const SizedBox(height: 16),

                      // ── Banners ────────────────────────────────────────
                      if (_success != null) ...[
                        _StatusBanner(message: _success!, color: _C.green,
                            icon: Icons.check_circle_rounded),
                        const SizedBox(height: 16),
                      ],
                      if (_error != null) ...[
                        _StatusBanner(message: _error!, color: _C.red,
                            icon: Icons.error_rounded),
                        const SizedBox(height: 16),
                      ],

                      // ── Submit ─────────────────────────────────────────
                      _SubmitButton(
                        label:   _loading ? 'Placing Order…' : 'Confirm Sell Order',
                        color:   _C.red,
                        loading: _loading,
                        icon:    Icons.trending_down_rounded,
                        onTap:   _loading ? null : _submit,
                      ),
                      const SizedBox(height: 16),

                      // ── Disclaimer ─────────────────────────────────────
                      const _Disclaimer(),
                    ],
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

// ─────────────────────────────────────────────────────────────────────────────
// SECURITY DROPDOWN WIDGET  (now backed by the user's holdings)
// ─────────────────────────────────────────────────────────────────────────────
class _SecurityDropdown extends StatelessWidget {
  final List<_SellableSecurity>         securities;
  final _SellableSecurity?              selected;
  final bool                            loading;
  final String?                         error;
  final Color                           color;
  final ValueChanged<_SellableSecurity> onChanged;
  final VoidCallback                    onRetry;

  const _SecurityDropdown({
    required this.securities,
    required this.selected,
    required this.loading,
    required this.error,
    required this.color,
    required this.onChanged,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // ── Loading state ─────────────────────────────────────────────────────
    if (loading) {
      return Container(
        height: 54,
        decoration: BoxDecoration(
          color: _C.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.grey.withOpacity(0.3)),
        ),
        child: const Center(
          child: SizedBox(
            width: 20, height: 20,
            child: CircularProgressIndicator(color: _C.blue, strokeWidth: 2),
          ),
        ),
      );
    }

    // ── Error state ───────────────────────────────────────────────────────
    if (error != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.red.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.red.withOpacity(0.3)),
        ),
        child: Row(children: [
          const Icon(Icons.wifi_off_rounded, color: _C.red, size: 16),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Could not load your holdings.',
                style: TextStyle(color: _C.red, fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _C.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _C.red.withOpacity(0.3)),
              ),
              child: const Text('Retry',
                  style: TextStyle(color: _C.red, fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      );
    }

    // ── Empty state (no sellable holdings) ─────────────────────────────────
    if (securities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.grey.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.grey.withOpacity(0.25)),
        ),
        child: Row(children: [
          Icon(Icons.inbox_rounded, color: _C.grey, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text('You have no shares available to sell.',
                style: TextStyle(color: _C.grey, fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ]),
      );
    }

    // ── Dropdown ──────────────────────────────────────────────────────────
    return Container(
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: selected != null ? color.withOpacity(0.45) : _C.grey.withOpacity(0.3),
            width: selected != null ? 1.5 : 1),
        boxShadow: [
          BoxShadow(color: _C.grey.withOpacity(0.08),
              blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_SellableSecurity>(
          value: selected,
          isExpanded: true,
          hint: Text('Select a security…',
              style: TextStyle(color: _C.grey, fontSize: 14)),
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: color),
          dropdownColor: _C.white,
          borderRadius: BorderRadius.circular(14),
          onChanged: (s) {
            if (s != null) {
              HapticFeedback.selectionClick();
              onChanged(s);
            }
          },
          items: securities.map((s) => DropdownMenuItem<_SellableSecurity>(
            value: s,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                // Coloured avatar
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: color.withOpacity(0.25)),
                  ),
                  child: Center(
                    child: Text(
                      s.name.substring(0, min(2, s.name.length)),
                      style: TextStyle(color: color, fontSize: 11,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(s.name,
                          style: const TextStyle(color: _C.black,
                              fontSize: 13, fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis),
                      Text('TZS ${s.marketPrice.toStringAsFixed(2)} • ${s.maxShares} available',
                          style: TextStyle(color: color, fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ]),
            ),
          )).toList(),
          // What shows in the collapsed field
          selectedItemBuilder: (_) => securities.map((s) => Align(
            alignment: Alignment.centerLeft,
            child: Row(children: [
              Icon(Icons.business_rounded, color: color, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(s.name,
                    style: TextStyle(color: color, fontSize: 14,
                        fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis),
              ),
              Text('TZS ${s.marketPrice.toStringAsFixed(2)}',
                  style: TextStyle(color: color.withOpacity(0.7),
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          )).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PRICE INPUT  (editable, auto-filled)
// ─────────────────────────────────────────────────────────────────────────────
class _PriceInput extends StatelessWidget {
  final TextEditingController controller;
  final Color color;
  final ValueChanged<String> onChanged;

  const _PriceInput({
    required this.controller,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: _C.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _C.grey.withOpacity(0.3)),
    ),
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      style: const TextStyle(color: _C.black, fontSize: 15,
          fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        hintText: 'e.g. 1000.00',
        hintStyle: TextStyle(color: _C.grey, fontSize: 14),
        //  prefixIcon: Icon(Icons.attach_money_rounded, color: color, size: 18),
        border: InputBorder.none,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        suffixText: 'TZS',
        suffixStyle: TextStyle(color: color.withOpacity(0.6), fontSize: 12,
            fontWeight: FontWeight.w700),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARES INPUT — typed directly, snapped to multiples of 10
// ─────────────────────────────────────────────────────────────────────────────
class _SharesInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final Color color;
  final ValueChanged<String> onTyped;      // fired on every keystroke
  final ValueChanged<String> onSubmitted;  // fired on blur / keyboard "done" — snaps to x10
  final ValueChanged<int> onStep;          // +10 / -10 buttons

  const _SharesInput({
    required this.controller,
    required this.focusNode,
    required this.color,
    required this.onTyped,
    required this.onSubmitted,
    required this.onStep,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: _C.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _C.grey.withOpacity(0.3)),
    ),
    child: Row(children: [
      _Btn(label: '−10', color: color, onTap: () => onStep(-10)),
      const SizedBox(width: 10),
      Expanded(
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onTyped,
          onSubmitted: onSubmitted,
          style: const TextStyle(color: _C.black, fontSize: 22,
              fontWeight: FontWeight.w900, letterSpacing: -0.5),
          decoration: InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            hintText: '10',
            hintStyle: TextStyle(color: _C.grey, fontSize: 22,
                fontWeight: FontWeight.w900),
            suffixText: '  shares',
            suffixStyle: TextStyle(color: _C.grey, fontSize: 11,
                fontWeight: FontWeight.w600),
          ),
        ),
      ),
      const SizedBox(width: 10),
      _Btn(label: '+10', color: color, onTap: () => onStep(10)),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED WIDGETS
// ─────────────────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(label,
      style: TextStyle(color: _C.grey, fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 0.4));
}

class _Btn extends StatelessWidget {
  final String label; final Color color; final VoidCallback onTap;
  const _Btn({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () { HapticFeedback.selectionClick(); onTap(); },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 12,
              fontWeight: FontWeight.w800)),
    ),
  );
}

class _TotalCard extends StatelessWidget {
  final double total; final int shares; final Color color; final String label;
  const _TotalCard({required this.total, required this.shares,
    required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color.withOpacity(0.06),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: _C.grey, fontSize: 11,
            fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('$shares shares',
            style: TextStyle(color: _C.grey.withOpacity(0.7), fontSize: 10)),
      ]),
      Text(_fmtMoney(total),
          style: TextStyle(color: color, fontSize: 20,
              fontWeight: FontWeight.w900, letterSpacing: -0.5)),
    ]),
  );
}

class _StatusBanner extends StatelessWidget {
  final String message; final Color color; final IconData icon;
  const _StatusBanner({required this.message, required this.color,
    required this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.25)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(message,
          style: TextStyle(color: color, fontSize: 12,
              fontWeight: FontWeight.w600))),
    ]),
  );
}

class _SubmitButton extends StatelessWidget {
  final String label; final Color color; final bool loading;
  final IconData icon; final VoidCallback? onTap;
  const _SubmitButton({required this.label, required this.color,
    required this.loading, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: loading
              ? [color.withOpacity(0.4), color.withOpacity(0.3)]
              : [color, color.withOpacity(0.75)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: loading ? [] : [
          BoxShadow(color: color.withOpacity(0.35),
              blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Center(
        child: loading
            ? const SizedBox(width: 22, height: 22,
            child: CircularProgressIndicator(
                color: _C.white, strokeWidth: 2.5))
            : Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: _C.white, size: 18),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: _C.white,
              fontSize: 15, fontWeight: FontWeight.w900,
              letterSpacing: 0.3)),
        ]),
      ),
    ),
  );
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _C.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _C.grey.withOpacity(0.25)),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline_rounded, size: 14, color: _C.grey),
      const SizedBox(width: 8),
      Expanded(child: Text(
        'You can only sell securities you currently hold, up to the '
            'quantity shown available. Orders are subject to market '
            'conditions and DSE regulations. Prices may differ from '
            'execution price. This is a UAT environment — no real trades '
            'are placed.',
        style: TextStyle(color: _C.grey, fontSize: 10, height: 1.5),
      )),
    ]),
  );
}