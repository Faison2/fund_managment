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
  static String get apiPassword => apiPasswords[currentEnvironment]!;
  static String get nidaBaseUrl => nidaBaseUrls[currentEnvironment]!;
  static String get nidaApiKey => nidaApiKeys[currentEnvironment]!;
  static String get environmentName => currentEnvironment.toString().split('.').last.toUpperCase();
}