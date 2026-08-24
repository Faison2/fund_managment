import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tsl/constants/secure_storage.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TSL BRAND PALETTE  (official colors only)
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
// SECURITY MODEL
// ─────────────────────────────────────────────────────────────────────────────
class _Security {
  final String name;
  final String ref;
  final double marketPrice;

  const _Security({
    required this.name,
    required this.ref,
    required this.marketPrice,
  });

  factory _Security.fromJson(Map<String, dynamic> j) => _Security(
    name:        (j['securityName'] as String).trim(),
    ref:         (j['securityRef']  as String).trim(),
    marketPrice: (j['marketPrice']  as num).toDouble(),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// MARKET WATCH API
// ─────────────────────────────────────────────────────────────────────────────
class _MarketWatchApi {
  static const _url = 'https://bo.tsl.co.tz/DSEAPI/Home/GetMarketWatch';

  static Future<List<_Security>> fetch() async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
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
      if ((json['code'] as int) != 9000) throw Exception('API error: ${json['message']}');

      final data = (json['data'] as List<dynamic>).cast<Map<String, dynamic>>();
      return data.map(_Security.fromJson).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    } finally {
      client.close();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARKET ORDERS MODEL (order book depth for a single security)
// ─────────────────────────────────────────────────────────────────────────────
class _MarketOrder {
  final double buyPrice;
  final int    buyQuantity;
  final double sellPrice;
  final int    sellQuantity;

  const _MarketOrder({
    required this.buyPrice,
    required this.buyQuantity,
    required this.sellPrice,
    required this.sellQuantity,
  });

  factory _MarketOrder.fromJson(Map<String, dynamic> j) => _MarketOrder(
    buyPrice:     (j['buyPrice']     as num?)?.toDouble() ?? 0,
    buyQuantity:  (j['buyQuantity']  as num?)?.toInt()    ?? 0,
    sellPrice:    (j['sellPrice']    as num?)?.toDouble() ?? 0,
    sellQuantity: (j['sellQuantity'] as num?)?.toInt()    ?? 0,
  );
}

class _MarketOrders {
  final double bestSellPrice;
  final double bestBuyPrice;
  final List<_MarketOrder> orders;

  const _MarketOrders({
    required this.bestSellPrice,
    required this.bestBuyPrice,
    required this.orders,
  });

  factory _MarketOrders.fromJson(Map<String, dynamic> j) => _MarketOrders(
    bestSellPrice: (j['bestSellPrice'] as num?)?.toDouble() ?? 0,
    bestBuyPrice:  (j['bestBuyPrice']  as num?)?.toDouble() ?? 0,
    orders: ((j['orders'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map(_MarketOrder.fromJson)
        .toList(),
  );

  // Total shares currently offered for sale across the book — i.e. what's
  // actually available for a buyer to pick up right now.
  int get availableToBuy => orders.fold<int>(0, (s, o) => s + o.sellQuantity);
}

// ─────────────────────────────────────────────────────────────────────────────
// MARKET ORDERS API (order book for a selected security)
// ─────────────────────────────────────────────────────────────────────────────
class _MarketOrdersApi {
  static const _url = 'https://bo.tsl.co.tz/DSEAPI/Home/GetMarketOrders';

  static Future<_MarketOrders> fetch(String securityReference) async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.postUrl(Uri.parse(_url));
      request.headers
        ..set('Accept',       'application/json')
        ..set('Content-Type', 'application/json')
        ..set('User-Agent',   'DSEApp/1.0 (Flutter; Dart)');

      request.write(jsonEncode({
        'payload': {
          'nidaNumber':        nida,
          'securityReference': securityReference,
        },
        'signature': '',
      }));

      final response = await request.close();
      final body     = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

      final json = jsonDecode(body) as Map<String, dynamic>;
      if ((json['code'] as int) != 9000) throw Exception('API error: ${json['message']}');

      return _MarketOrders.fromJson(json['data'] as Map<String, dynamic>);
    } finally {
      client.close();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BUY API
// ─────────────────────────────────────────────────────────────────────────────
class _BuyApi {
  static const _url = 'https://bo.tsl.co.tz/DSEAPI/Home/BuyShares';

  static Future<Map<String, dynamic>> buyShares({
    required String securityReference,
    required double price,
    required int    shares,
  }) async {
    final nida = await SecureStorage.read('nida_number') ?? '';
    if (nida.isEmpty) throw Exception('NIDA number not set. Please log in again.');

    final client = HttpClient();
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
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
        'securityReference': securityReference,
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

/// Snaps a raw share count to the nearest positive multiple of 10 (min 10).
int _snapToMultipleOf10(int raw) {
  if (raw <= 0) return 10;
  final snapped = (raw / 10).round() * 10;
  return snapped < 10 ? 10 : snapped;
}

// ─────────────────────────────────────────────────────────────────────────────
// BUY SHARES PAGE
// ─────────────────────────────────────────────────────────────────────────────
class BuySharesPage extends StatefulWidget {
  const BuySharesPage({Key? key}) : super(key: key);

  @override
  State<BuySharesPage> createState() => _BuySharesPageState();
}

class _BuySharesPageState extends State<BuySharesPage>
    with SingleTickerProviderStateMixin {

  List<_Security> _securities    = [];
  bool            _loadingMarket = true;
  String?         _marketError;

  _Security? _selected;

  // ── Order book / available shares for the selected security ───────────────
  _MarketOrders? _marketOrders;
  bool           _loadingOrders = false;
  String?        _ordersError;

  late TextEditingController _priceCtrl;

  // ── Shares (typed directly, snapped to multiples of 10) ───────────────────
  int _shares = 100;
  late TextEditingController _sharesCtrl;
  late FocusNode _sharesFocus;

  bool    _loading = false;
  String? _error;
  String? _success;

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
      // Snap to nearest multiple of 10 when the field loses focus.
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

  Future<void> _loadSecurities() async {
    setState(() { _loadingMarket = true; _marketError = null; });
    try {
      final list = await _MarketWatchApi.fetch();
      setState(() { _securities = list; _loadingMarket = false; });
    } catch (e) {
      setState(() { _loadingMarket = false; _marketError = e.toString(); });
    }
  }

  Future<void> _loadMarketOrders(String securityReference) async {
    setState(() { _loadingOrders = true; _ordersError = null; _marketOrders = null; });
    try {
      final orders = await _MarketOrdersApi.fetch(securityReference);
      setState(() { _marketOrders = orders; _loadingOrders = false; });
    } catch (e) {
      setState(() { _loadingOrders = false; _ordersError = e.toString(); });
    }
  }

  void _onSecuritySelected(_Security s) {
    setState(() {
      _selected       = s;
      _priceCtrl.text = s.marketPrice.toStringAsFixed(2);
      _error          = null;
      _success        = null;
    });
    _loadMarketOrders(s.ref);
  }

  // ── Shares: live typing (no snapping yet, so the user isn't fought while typing) ──
  void _onSharesTyped(String v) {
    final parsed = int.tryParse(v);
    if (parsed != null) setState(() => _shares = parsed);
  }

  // ── Shares: commit + snap to nearest multiple of 10 ───────────────────────
  void _commitShares(String v) {
    final parsed  = int.tryParse(v) ?? _shares;
    final snapped = _snapToMultipleOf10(parsed);
    setState(() {
      _shares = snapped;
      _sharesCtrl.text = '$snapped';
      _sharesCtrl.selection =
          TextSelection.collapsed(offset: _sharesCtrl.text.length);
    });
  }

  // ── Step buttons (+/- 10, always stay on a multiple of 10) ────────────────
  void _stepShares(int delta) {
    final next = _snapToMultipleOf10(_shares + delta);
    setState(() {
      _shares = next;
      _sharesCtrl.text = '$next';
      _sharesCtrl.selection =
          TextSelection.collapsed(offset: _sharesCtrl.text.length);
    });
  }

  double get _total {
    final p = double.tryParse(_priceCtrl.text) ?? 0;
    return p * _shares;
  }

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

    HapticFeedback.heavyImpact();
    setState(() { _loading = true; _error = null; _success = null; });

    try {
      final result = await _BuyApi.buyShares(
        securityReference: _selected!.ref,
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

              // ── App bar ─────────────────────────────────────────────────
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
                      color: _C.teal.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.teal.withOpacity(0.35)),
                    ),
                    child: const Icon(Icons.trending_up_rounded,
                        color: _C.teal, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Buy Shares',
                        style: TextStyle(color: _C.black, fontSize: 17,
                            fontWeight: FontWeight.w900, letterSpacing: -0.3)),
                    Text('DSE — Dar es Salaam Stock Exchange',
                        style: TextStyle(color: _C.grey, fontSize: 9)),
                  ]),
                ]),
                actions: [
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _C.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _C.grey.withOpacity(0.3)),
                      ),
                      child: const Icon(Icons.refresh_rounded,
                          size: 14, color: _C.teal),
                    ),
                    onPressed: _loadingMarket ? null : _loadSecurities,
                  ),
                ],
              ),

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
                            colors: [_C.teal, _C.blue],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: _C.teal.withOpacity(0.30),
                                blurRadius: 20, offset: const Offset(0, 8)),
                          ],
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(
                                _selected != null ? _selected!.name : 'BUY ORDER',
                                style: const TextStyle(
                                    color: _C.white, fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.8),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _priceCtrl.text.isNotEmpty
                                    ? 'At TZS ${_priceCtrl.text} per share'
                                    : 'Select a security below',
                                style: TextStyle(color: _C.white.withOpacity(0.75), fontSize: 12),
                              ),
                            ]),
                          ),
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                              color: _C.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                              border: Border.all(color: _C.white.withOpacity(0.3)),
                            ),
                            child: const Icon(Icons.arrow_upward_rounded,
                                color: _C.white, size: 26),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 24),

                      const _SectionLabel(label: 'Security'),
                      const SizedBox(height: 8),
                      _SecurityDropdown(
                        securities: _securities,
                        selected:   _selected,
                        loading:    _loadingMarket,
                        error:      _marketError,
                        color:      _C.teal,
                        onChanged:  _onSecuritySelected,
                        onRetry:    _loadSecurities,
                      ),
                      const SizedBox(height: 16),

                      // ── Available shares (order book) for the selected security ──
                      if (_selected != null) ...[
                        _MarketOrdersCard(
                          loading: _loadingOrders,
                          error:   _ordersError,
                          orders:  _marketOrders,
                          color:   _C.teal,
                          onRetry: () => _loadMarketOrders(_selected!.ref),
                        ),
                        const SizedBox(height: 16),
                      ],

                      const _SectionLabel(label: 'Price per Share (TZS)'),
                      const SizedBox(height: 8),
                      _PriceInput(
                        controller: _priceCtrl,
                        color:      _C.teal,
                        onChanged:  (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),

                      // ── Shares — typeable, snapped to multiples of 10 ──
                      const _SectionLabel(label: 'Number of Shares (multiples of 10)'),
                      const SizedBox(height: 8),
                      _SharesInput(
                        controller: _sharesCtrl,
                        focusNode:  _sharesFocus,
                        color:      _C.teal,
                        onTyped:     _onSharesTyped,
                        onSubmitted: _commitShares,
                        onStep:      _stepShares,
                      ),
                      const SizedBox(height: 24),

                      _TotalCard(
                        total:  _total,
                        shares: _shares,
                        color:  _C.teal,
                        label:  'Estimated Buy Total',
                      ),
                      const SizedBox(height: 16),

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

                      _SubmitButton(
                        label:   _loading ? 'Placing Order…' : 'Confirm Buy Order',
                        color:   _C.teal,
                        loading: _loading,
                        icon:    Icons.trending_up_rounded,
                        onTap:   _loading ? null : _submit,
                      ),
                      const SizedBox(height: 16),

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
// MARKET ORDERS CARD (available shares / order book depth)
// ─────────────────────────────────────────────────────────────────────────────
class _MarketOrdersCard extends StatelessWidget {
  final bool           loading;
  final String?        error;
  final _MarketOrders? orders;
  final Color          color;
  final VoidCallback   onRetry;

  const _MarketOrdersCard({
    required this.loading,
    required this.error,
    required this.orders,
    required this.color,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: _C.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.grey.withOpacity(0.3)),
        ),
        child: const Center(
          child: SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(color: _C.teal, strokeWidth: 2)),
        ),
      );
    }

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
            child: Text('Could not load available shares.',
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

    final o = orders;
    if (o == null) return const SizedBox.shrink();

    final available = o.availableToBuy;
    final hasDepth  = o.bestSellPrice > 0 || o.bestBuyPrice > 0 || available > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.20)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.stacked_line_chart_rounded, size: 15, color: color),
          const SizedBox(width: 6),
          Text('Available on the Market',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
          const Spacer(),
          GestureDetector(
            onTap: onRetry,
            child: Icon(Icons.refresh_rounded, size: 15, color: color.withOpacity(0.6)),
          ),
        ]),
        const SizedBox(height: 12),
        if (!hasDepth)
          Text('No open orders on the book right now.',
              style: TextStyle(color: _C.grey, fontSize: 11))
        else
          Row(children: [
            Expanded(
              child: _OrderStat(
                label: 'Shares Available',
                value: '$available',
                color: color,
              ),
            ),
            Container(width: 1, height: 32, color: color.withOpacity(0.15),
                margin: const EdgeInsets.symmetric(horizontal: 12)),
            Expanded(
              child: _OrderStat(
                label: 'Best Sell Price',
                value: o.bestSellPrice > 0
                    ? 'TZS ${o.bestSellPrice.toStringAsFixed(2)}'
                    : '—',
                color: _C.red,
              ),
            ),
            Container(width: 1, height: 32, color: color.withOpacity(0.15),
                margin: const EdgeInsets.symmetric(horizontal: 12)),
            Expanded(
              child: _OrderStat(
                label: 'Best Buy Price',
                value: o.bestBuyPrice > 0
                    ? 'TZS ${o.bestBuyPrice.toStringAsFixed(2)}'
                    : '—',
                color: _C.green,
              ),
            ),
          ]),
      ]),
    );
  }
}

class _OrderStat extends StatelessWidget {
  final String label; final String value; final Color color;
  const _OrderStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w900)),
      const SizedBox(height: 2),
      Text(label, style: TextStyle(color: _C.grey, fontSize: 9, fontWeight: FontWeight.w600)),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// SECURITY DROPDOWN
// ─────────────────────────────────────────────────────────────────────────────
class _SecurityDropdown extends StatelessWidget {
  final List<_Security>         securities;
  final _Security?              selected;
  final bool                    loading;
  final String?                 error;
  final Color                   color;
  final ValueChanged<_Security> onChanged;
  final VoidCallback            onRetry;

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
    if (loading) {
      return Container(
        height: 54,
        decoration: BoxDecoration(
          color: _C.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _C.grey.withOpacity(0.3)),
        ),
        child: const Center(
          child: SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(color: _C.teal, strokeWidth: 2)),
        ),
      );
    }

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
            child: Text('Could not load securities.',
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
        child: DropdownButton<_Security>(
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
          items: securities.map((s) => DropdownMenuItem<_Security>(
            value: s,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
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
                      Text('TZS ${s.marketPrice.toStringAsFixed(2)}',
                          style: TextStyle(color: color, fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ]),
            ),
          )).toList(),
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
// PRICE INPUT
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
      style: const TextStyle(color: _C.black, fontSize: 15, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        hintText: 'e.g. 1000.00',
        hintStyle: TextStyle(color: _C.grey, fontSize: 14),
        // prefixIcon: Icon(Icons.attach_money_rounded, color: color, size: 18),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        suffixText: 'TZS',
        suffixStyle: TextStyle(color: color.withOpacity(0.6), fontSize: 12, fontWeight: FontWeight.w700),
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
            hintText: '100',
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
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
    ),
  );
}

class _TotalCard extends StatelessWidget {
  final double total; final int shares;
  final Color color;  final String label;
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
        Text(label, style: TextStyle(color: _C.grey, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('$shares shares', style: TextStyle(color: _C.grey.withOpacity(0.7), fontSize: 10)),
      ]),
      Text(_fmtMoney(total),
          style: TextStyle(color: color, fontSize: 20,
              fontWeight: FontWeight.w900, letterSpacing: -0.5)),
    ]),
  );
}

class _StatusBanner extends StatelessWidget {
  final String message; final Color color; final IconData icon;
  const _StatusBanner({required this.message, required this.color, required this.icon});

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
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );
}

class _SubmitButton extends StatelessWidget {
  final String label;   final Color color;
  final bool loading;   final IconData icon;
  final VoidCallback?   onTap;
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
              : [_C.teal, _C.blue],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: loading ? [] : [
          BoxShadow(color: _C.teal.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Center(
        child: loading
            ? const SizedBox(width: 22, height: 22,
            child: CircularProgressIndicator(color: _C.white, strokeWidth: 2.5))
            : Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: _C.white, size: 18),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: _C.white,
              fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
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
        'Orders are subject to market conditions and DSE regulations. '
            'Prices may differ from execution price. '
            'This is a UAT environment — no real trades are placed.',
        style: TextStyle(color: _C.grey, fontSize: 10, height: 1.5),
      )),
    ]),
  );
}