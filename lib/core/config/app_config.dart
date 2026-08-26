enum Environment {
  staging,
  production,
}

class AppConfig {
  final Environment environment;
  final String appName;
  final String baseUrl;

  static AppConfig? _instance;

  AppConfig._({
    required this.environment,
    required this.appName,
    required this.baseUrl,
  });

  static void initialize({
    required Environment environment,
    required String appName,
    required String baseUrl,
  }) {
    _instance = AppConfig._(
      environment: environment,
      appName: appName,
      baseUrl: baseUrl,
    );
  }

  static AppConfig get instance {
    if (_instance == null) {
      throw Exception(
        'AppConfig has not been initialized. Call AppConfig.initialize() in your flavor main entry file.',
      );
    }
    return _instance!;
  }

  bool get isProduction => environment == Environment.production;
  bool get isStaging => environment == Environment.staging;
}
