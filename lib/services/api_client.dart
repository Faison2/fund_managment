import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:tsl/config/environment_config.dart';
import 'package:tsl/constants/app_logger.dart';
import 'package:tsl/constants/secure_storage.dart';

/// Single entry point for every FMS API call.
///
/// The server now issues a short-lived JWT that identifies the *API
/// application* (the API username) — see `TSL_MOBILE_LOGIN_TOKEN.md`. Each call
/// sends it as `Authorization: Bearer <token>` instead of repeating the static
/// `APIPassword` in the body.
///
/// Production currently runs `AuthMode = Dual`: calls with or without the token
/// are accepted. So this client degrades gracefully — if the token cannot be
/// fetched it falls back to sending `APIUsername`/`APIPassword`, exactly as the
/// app did before. When the server moves to `JwtOnly` the fallback simply stops
/// working server-side and the token path takes over with no further changes
/// here.
///
/// The token is **not** the investor's identity: every call must still carry its
/// own account field (`cdsNumber`, or `cdsNo` for `Home/CreateSubAccounts`).
class ApiClient {
  ApiClient._();

  // ── Token storage keys (allowlisted in SecureStorage) ──────────────────────
  static const _tokenKey = 'api_access_token';
  static const _expiryKey = 'api_token_expires_at';

  /// Refresh this early so a token does not expire mid-flight.
  static const _expirySafetyMargin = Duration(minutes: 2);

  /// How long to stop asking for a token after a 429.
  static const _rateLimitBackoff = Duration(minutes: 5);

  static const _defaultTimeout = Duration(seconds: 30);

  /// Endpoints that happen before there is a token, or that need none at all.
  /// These keep sending `APIUsername`/`APIPassword`.
  static const Set<String> unauthenticatedPaths = {
    'Auth/Token',
    'Home/Health',
    'Home/Userlogin',
    'Home/UserSignUp',
    'Home/RequestReset',
    'Home/ConfirmReset',
  };

  static http.Client _client = http.Client();

  /// Swaps the transport so tests can assert on headers and bodies.
  @visibleForTesting
  static void setClientForTesting(http.Client client) {
    _client = client;
    _token = null;
    _expiresAt = null;
    _pendingFetch = null;
    _backoffUntil = null;
  }

  static String? _token;
  static DateTime? _expiresAt;

  /// De-duplicates concurrent token fetches — the dashboard fires five calls at
  /// once on load, and without this each one would mint its own token.
  static Future<String?>? _pendingFetch;

  static DateTime? _backoffUntil;

  /// Invoked when a 401 survives a token refresh. The app hooks this up to send
  /// the user back to the login screen.
  static void Function()? onSessionExpired;

  // ── Token lifecycle ────────────────────────────────────────────────────────

  /// Fetches a token if there isn't a usable one cached. Safe to call on app
  /// start and after login; cheap when a valid token is already held.
  static Future<void> ensureToken() async {
    await _currentToken();
  }

  /// Drops the token from memory and secure storage. Call at logout.
  static Future<void> clearToken() async {
    _token = null;
    _expiresAt = null;
    await SecureStorage.remove(_tokenKey);
    await SecureStorage.remove(_expiryKey);
  }

  /// Returns a usable token, loading from storage or fetching as needed.
  /// Returns null when no token could be obtained — callers then fall back to
  /// username/password (Dual mode).
  static Future<String?> _currentToken() async {
    if (_token != null && !_isExpired(_expiresAt)) return _token;

    // Survives an app restart within the 2h window.
    final stored = await SecureStorage.read(_tokenKey);
    final storedExpiry = await SecureStorage.read(_expiryKey);
    if (stored != null && stored.isNotEmpty) {
      final expiry = DateTime.tryParse(storedExpiry ?? '');
      if (!_isExpired(expiry)) {
        _token = stored;
        _expiresAt = expiry;
        return _token;
      }
      await clearToken();
    }

    return _fetchToken();
  }

  static bool _isExpired(DateTime? expiry) {
    if (expiry == null) return true;
    return DateTime.now().toUtc().isAfter(
      expiry.toUtc().subtract(_expirySafetyMargin),
    );
  }

  /// `POST /Auth/Token`. Never throws: a failure means "carry on without a
  /// token", which Dual mode still accepts.
  static Future<String?> _fetchToken() {
    final pending = _pendingFetch;
    if (pending != null) return pending;

    final fetch = _fetchTokenOnce().whenComplete(() => _pendingFetch = null);
    _pendingFetch = fetch;
    return fetch;
  }

  static Future<String?> _fetchTokenOnce() async {
    final backoff = _backoffUntil;
    if (backoff != null && DateTime.now().isBefore(backoff)) {
      AppLogger.warn('Token fetch suppressed — backing off after 429');
      return null;
    }

    try {
      final res = await _client
          .post(
            Uri.parse('${EnvironmentConfig.apiRootUrl}/Auth/Token'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'APIUsername': EnvironmentConfig.apiUsername,
              'APIPassword': EnvironmentConfig.apiPassword,
            }),
          )
          .timeout(_defaultTimeout);

      if (res.statusCode == 429) {
        _backoffUntil = DateTime.now().add(_rateLimitBackoff);
        AppLogger.warn('Token endpoint rate-limited (429)');
        return null;
      }

      if (res.statusCode != 200) {
        AppLogger.warn('Token fetch failed — HTTP ${res.statusCode}');
        return null;
      }

      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;

      if (body['status']?.toString().toLowerCase() != 'success') {
        AppLogger.warn('Token fetch refused: ${body['statusDesc']}');
        return null;
      }

      final data = body['data'];
      if (data is! Map<String, dynamic>) return null;

      final token = data['access_token']?.toString();
      if (token == null || token.isEmpty) return null;

      _token = token;
      _expiresAt = _readExpiry(data);
      _backoffUntil = null;

      await SecureStorage.write(_tokenKey, token);
      final expiry = _expiresAt;
      if (expiry != null) {
        await SecureStorage.write(_expiryKey, expiry.toUtc().toIso8601String());
      }

      // Deliberately does not log the token itself.
      AppLogger.info('API token issued, valid until ${_expiresAt?.toUtc()}');
      return token;
    } catch (e) {
      AppLogger.warn('Token fetch error — continuing with credentials', e);
      return null;
    }
  }

  /// Prefers `expires_in` (seconds); falls back to `expires_at`, whose exact
  /// format the spec leaves open, then to the documented 2h lifetime.
  static DateTime _readExpiry(Map<String, dynamic> data) {
    final expiresIn = data['expires_in'];
    final seconds = expiresIn is num
        ? expiresIn.toInt()
        : int.tryParse(expiresIn?.toString() ?? '');
    if (seconds != null && seconds > 0) {
      return DateTime.now().toUtc().add(Duration(seconds: seconds));
    }

    final parsed = DateTime.tryParse(data['expires_at']?.toString() ?? '');
    if (parsed != null) return parsed.toUtc();

    return DateTime.now().toUtc().add(const Duration(hours: 2));
  }

  // ── Requests ───────────────────────────────────────────────────────────────

  /// POSTs to the FMS API.
  ///
  /// [path] is relative to the API root (`'Home/UserBasicDetails'`) or an
  /// absolute URL. Credentials and the `Authorization` header are added here —
  /// callers pass only the business fields, including the account number the
  /// endpoint needs.
  ///
  /// Set [authenticated] to false for endpoints in [unauthenticatedPaths]; it is
  /// inferred from [path] when left alone.
  static Future<http.Response> post(
    String path, {
    Map<String, dynamic> body = const {},
    bool? authenticated,
    Duration timeout = _defaultTimeout,
    Map<String, String> extraHeaders = const {},
  }) async {
    final url = _resolve(path);
    final needsToken = authenticated ?? !_isUnauthenticated(path);

    if (!needsToken) {
      return _send(url, _withCredentials(body), null, timeout, extraHeaders);
    }

    final token = await _currentToken();
    var res = await _send(
      url,
      _bodyFor(body, token),
      token,
      timeout,
      extraHeaders,
    );

    // A 401 means the token was missing, invalid or expired — Dual mode refuses
    // it even when credentials are also present, so the password cannot carry
    // the call. Clear it, mint a fresh one, retry once.
    if (res.statusCode == 401 && token != null) {
      AppLogger.warn('401 on $path — refreshing token and retrying once');
      await clearToken();
      final fresh = await _fetchToken();
      if (fresh != null) {
        res = await _send(
          url,
          _bodyFor(body, fresh),
          fresh,
          timeout,
          extraHeaders,
        );
      }
    }

    if (res.statusCode == 401) {
      await clearToken();
      AppLogger.warn('Authentication failed on $path — session expired');
      onSessionExpired?.call();
    } else if (res.statusCode == 403) {
      // "Token does not match APIUsername in the request" — only possible if a
      // caller smuggled credentials into the body alongside a token.
      AppLogger.error('403 on $path — token/APIUsername mismatch');
    } else if (res.statusCode == 429) {
      _backoffUntil = DateTime.now().add(_rateLimitBackoff);
      AppLogger.warn('429 on $path — too many failed auth attempts');
    } else if (res.statusCode == 500) {
      AppLogger.error('500 on $path — possible server auth misconfiguration');
    }

    return res;
  }

  /// GET, for endpoints that take no body (for example `Home/Health`).
  static Future<http.Response> get(
    String path, {
    bool? authenticated,
    Duration timeout = _defaultTimeout,
  }) async {
    final needsToken = authenticated ?? !_isUnauthenticated(path);
    final token = needsToken ? await _currentToken() : null;
    return _client
        .get(_resolve(path), headers: _headers(token))
        .timeout(timeout);
  }

  static Future<http.Response> _send(
    Uri url,
    Map<String, dynamic> body,
    String? token,
    Duration timeout,
    Map<String, String> extraHeaders,
  ) {
    return _client
        .post(
          url,
          headers: {..._headers(token), ...extraHeaders},
          body: jsonEncode(body),
        )
        .timeout(timeout);
  }

  static Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  /// With a token the credentials are left out entirely: they are redundant,
  /// and a mismatched `APIUsername` sent alongside a token is a 403.
  static Map<String, dynamic> _bodyFor(
    Map<String, dynamic> body,
    String? token,
  ) => token != null ? body : _withCredentials(body);

  static Map<String, dynamic> _withCredentials(Map<String, dynamic> body) => {
    'APIUsername': EnvironmentConfig.apiUsername,
    'APIPassword': EnvironmentConfig.apiPassword,
    ...body,
  };

  static bool _isUnauthenticated(String path) =>
      unauthenticatedPaths.contains(_normalise(path));

  /// Accepts `'Home/GetFunds'`, `'/Home/GetFunds'` or a full URL.
  static Uri _resolve(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.parse(path);
    }
    return Uri.parse('${EnvironmentConfig.apiRootUrl}/${_normalise(path)}');
  }

  static String _normalise(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      final segments = Uri.parse(path).pathSegments;
      return segments.length >= 2
          ? segments.sublist(segments.length - 2).join('/')
          : segments.join('/');
    }
    return path.startsWith('/') ? path.substring(1) : path;
  }
}
