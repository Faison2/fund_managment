import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tsl/config/environment_config.dart';
import 'package:tsl/services/api_client.dart';

/// One recorded request, so assertions can look at what actually went out.
class _Call {
  _Call(this.url, this.headers, this.body);
  final String url;
  final Map<String, String> headers;
  final Map<String, dynamic> body;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final root = EnvironmentConfig.apiRootUrl;
  late List<_Call> calls;

  /// Builds a stub transport. [tokenStatus]/[tokenBody] control `Auth/Token`;
  /// [handler] answers everything else.
  MockClient stub({
    int tokenStatus = 200,
    String? tokenBody,
    required http.Response Function(_Call call) handler,
  }) {
    return MockClient((request) async {
      final body = request.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(request.body) as Map<String, dynamic>;
      final call = _Call(request.url.toString(), request.headers, body);
      calls.add(call);

      if (request.url.path.endsWith('/Auth/Token')) {
        return http.Response(
          tokenBody ??
              jsonEncode({
                'status': 'success',
                'statusDesc': 'Token issued',
                'data': {
                  'access_token': 'test.jwt.token',
                  'token_type': 'Bearer',
                  'expires_in': 7200,
                  'expires_at': DateTime.now()
                      .toUtc()
                      .add(const Duration(hours: 2))
                      .toIso8601String(),
                },
              }),
          tokenStatus,
          headers: {'content-type': 'application/json'},
        );
      }
      return handler(call);
    });
  }

  http.Response ok([Map<String, dynamic>? data]) => http.Response(
    jsonEncode({'status': 'success', 'statusDesc': 'OK', 'data': data}),
    200,
    headers: {'content-type': 'application/json'},
  );

  http.Response refused(int code, String desc) => http.Response(
    jsonEncode({'status': 'failed', 'statusDesc': desc, 'data': null}),
    code,
    headers: {'content-type': 'application/json'},
  );

  setUp(() {
    calls = [];
    ApiClient.onSessionExpired = null;
  });

  tearDown(() => ApiClient.setClientForTesting(http.Client()));

  group('token acquisition', () {
    test(
      'fetches a token from Auth/Token before the first guarded call',
      () async {
        ApiClient.setClientForTesting(stub(handler: (_) => ok()));

        await ApiClient.post(
          'Home/UserBasicDetails',
          body: {'cdsNumber': 'FC00318'},
        );

        expect(calls.first.url, '$root/Auth/Token');
        expect(calls.first.body, {
          'APIUsername': EnvironmentConfig.apiUsername,
          'APIPassword': EnvironmentConfig.apiPassword,
        });
      },
    );

    test(
      'sends the token as a Bearer header and drops the credentials',
      () async {
        ApiClient.setClientForTesting(stub(handler: (_) => ok()));

        await ApiClient.post(
          'Home/UserBasicDetails',
          body: {'cdsNumber': 'FC00318'},
        );

        final call = calls.last;
        expect(call.url, '$root/Home/UserBasicDetails');
        expect(call.headers['Authorization'], 'Bearer test.jwt.token');
        // With a token the password must not be in the body — a mismatched
        // APIUsername alongside a token is a 403.
        expect(call.body.containsKey('APIPassword'), isFalse);
        expect(call.body.containsKey('APIUsername'), isFalse);
        // The token does not name the account, so cdsNumber still travels.
        expect(call.body['cdsNumber'], 'FC00318');
      },
    );

    test('reuses one token across concurrent calls', () async {
      ApiClient.setClientForTesting(stub(handler: (_) => ok()));

      await Future.wait([
        ApiClient.post('Home/GetFundsDetailed', body: {'cdsNumber': 'A'}),
        ApiClient.post('Home/GetTransactions', body: {'cdsNumber': 'A'}),
        ApiClient.post('Home/GetSMAPortfolios', body: {'cdsNumber': 'A'}),
      ]);

      final tokenCalls = calls.where((c) => c.url.endsWith('/Auth/Token'));
      expect(tokenCalls, hasLength(1));
    });
  });

  group('Dual-mode fallback', () {
    test(
      'falls back to APIUsername/APIPassword when the token call fails',
      () async {
        ApiClient.setClientForTesting(
          stub(tokenStatus: 500, tokenBody: '{}', handler: (_) => ok()),
        );

        await ApiClient.post('Home/GetFunds');

        final call = calls.last;
        expect(call.headers.containsKey('Authorization'), isFalse);
        expect(call.body['APIUsername'], EnvironmentConfig.apiUsername);
        expect(call.body['APIPassword'], EnvironmentConfig.apiPassword);
      },
    );

    test('pre-token endpoints never ask for a token', () async {
      ApiClient.setClientForTesting(stub(handler: (_) => ok()));

      await ApiClient.post(
        'Home/Userlogin',
        body: {'Username': 'u', 'Password': 'p'},
      );

      expect(calls.map((c) => c.url), ['$root/Home/Userlogin']);
      expect(calls.single.body['APIUsername'], EnvironmentConfig.apiUsername);
    });
  });

  group('refusals', () {
    test(
      'a 401 clears the token, refetches once and retries the call',
      () async {
        var guardedCalls = 0;
        ApiClient.setClientForTesting(
          stub(
            handler: (_) {
              guardedCalls++;
              return guardedCalls == 1
                  ? refused(401, 'Token has expired')
                  : ok({'Names': 'Test Investor'});
            },
          ),
        );

        final res = await ApiClient.post(
          'Home/UserBasicDetails',
          body: {'CDSNumber': 'FC00318'},
        );

        expect(res.statusCode, 200);
        expect(guardedCalls, 2);
        // One token up front, one after the 401.
        expect(calls.where((c) => c.url.endsWith('/Auth/Token')), hasLength(2));
      },
    );

    test('a 401 that survives the retry reports an expired session', () async {
      var expired = false;
      ApiClient.onSessionExpired = () => expired = true;
      ApiClient.setClientForTesting(
        stub(handler: (_) => refused(401, 'Invalid token')),
      );

      final res = await ApiClient.post(
        'Home/UserBasicDetails',
        body: {'CDSNumber': 'FC00318'},
      );

      expect(res.statusCode, 401);
      expect(expired, isTrue);
    });

    test(
      'a 429 on the token endpoint backs off instead of hammering it',
      () async {
        ApiClient.setClientForTesting(
          stub(tokenStatus: 429, tokenBody: '{}', handler: (_) => ok()),
        );

        await ApiClient.post('Home/GetFunds');
        await ApiClient.post('Home/GetFunds');

        expect(calls.where((c) => c.url.endsWith('/Auth/Token')), hasLength(1));
      },
    );
  });

  group('path resolution', () {
    test('resolves non-Home endpoints against the API root', () async {
      ApiClient.setClientForTesting(stub(handler: (_) => ok()));

      await ApiClient.post(
        'MinorAccounts/GetLinkedMinors',
        body: {'cdsNumber': 'FC00318'},
      );

      expect(calls.last.url, '$root/MinorAccounts/GetLinkedMinors');
    });
  });
}
