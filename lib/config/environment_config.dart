enum Environment { uat, production }

class EnvironmentConfig {
  static const Environment currentEnvironment = Environment.production;
  //static const Environment currentEnvironment = Environment.uat;

  // Root of the FMS API. `Auth/Token` lives here, alongside `Home/...`, so the
  // token endpoint cannot be reached from apiBaseUrls (which already ends in
  // `/Home`).
  static const Map<Environment, String> apiRootUrls = {
    Environment.uat: 'https://portaluat.tsl.co.tz/FMSAPI',
    Environment.production: 'https://portalprod.tsl.co.tz/FMSAPI',
  };

  static const Map<Environment, String> apiBaseUrls = {
    Environment.uat: 'https://portaluat.tsl.co.tz/FMSAPI/Home',
    Environment.production: 'https://portalprod.tsl.co.tz/FMSAPI/Home',
  };

  static const Map<Environment, String> apiUsernames = {
    Environment.uat: 'User2',
    Environment.production: 'User2',
  };

  // Baked-in default so a plain `flutter run` / IDE launch works without any
  // --dart-define. Passing --dart-define=API_PASSWORD=... still overrides it.
  // TODO(security): this ships readable inside the APK — move it behind a
  // backend proxy, or return to define-only once the build pipeline supplies
  // the value on every build (debug, profile and release).
  static const String _defaultApiPassword = 'CBZ1234#2';

  static const Map<Environment, String> apiPasswords = {
    Environment.uat:
        String.fromEnvironment('API_PASSWORD', defaultValue: _defaultApiPassword),
    Environment.production:
        String.fromEnvironment('API_PASSWORD', defaultValue: _defaultApiPassword),
  };

  // ✅ NIDA — doc only provides a single (prod) host and key, mislabeled "UAT"
  static const Map<Environment, String> nidaBaseUrls = {
    Environment.uat: 'https://portalprod.tsl.co.tz/NIDAAPI/',
    Environment.production: 'https://portalprod.tsl.co.tz/NIDAAPI/',
  };

  static const Map<Environment, String> nidaApiKeys = {
    Environment.uat: String.fromEnvironment('NIDA_API_KEY'),
    Environment.production: String.fromEnvironment('NIDA_API_KEY'),
  };

  static String get apiRootUrl => apiRootUrls[currentEnvironment]!;
  static String get apiBaseUrl => apiBaseUrls[currentEnvironment]!;
  static String get apiUsername => apiUsernames[currentEnvironment]!;
  static String get apiPassword => _require(apiPasswords[currentEnvironment]!, 'API_PASSWORD');
  static String get nidaBaseUrl => nidaBaseUrls[currentEnvironment]!;
  static String get nidaApiKey => _require(nidaApiKeys[currentEnvironment]!, 'NIDA_API_KEY');
  static String get environmentName => currentEnvironment.toString().split('.').last.toUpperCase();

  /// Credentials come from --dart-define at build time. Fail loudly when one is
  /// missing instead of silently sending an empty value to the API.
  static String _require(String value, String name) {
    if (value.isEmpty) {
      throw StateError('Missing $name. Pass it at build time: --dart-define=$name=<value>');
    }
    return value;
  }
}