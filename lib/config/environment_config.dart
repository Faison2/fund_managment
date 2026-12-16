enum Environment { uat, production }

class EnvironmentConfig {
  static const Environment currentEnvironment = Environment.production;
  //static const Environment currentEnvironment = Environment.uat;

  static const Map<Environment, String> apiBaseUrls = {
    Environment.uat: 'https://portaluat.tsl.co.tz/FMSAPI/Home',
    Environment.production: 'https://portalprod.tsl.co.tz/FMSAPI/Home',
  };

  static const Map<Environment, String> apiUsernames = {
    Environment.uat: 'User2',
    Environment.production: 'User2',
  };

  static const Map<Environment, String> apiPasswords = {
    Environment.uat: String.fromEnvironment('API_PASSWORD'),
    Environment.production: String.fromEnvironment('API_PASSWORD'),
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