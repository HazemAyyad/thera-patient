enum AppEnvironment { development, staging, production }

abstract final class AppConfig {
  static const String _environmentName = String.fromEnvironment(
    'THERA_ENV',
    defaultValue: 'development',
  );

  static const String _customApiUrl = String.fromEnvironment('THERA_API_URL');

  static AppEnvironment get environment => switch (_environmentName) {
    'production' => AppEnvironment.production,
    'staging' => AppEnvironment.staging,
    _ => AppEnvironment.development,
  };

  static String get apiBaseUrl {
    if (_customApiUrl.isNotEmpty) {
      return _customApiUrl;
    }

    return switch (environment) {
      AppEnvironment.development => 'http://127.0.0.1:8000/api/v1',
      AppEnvironment.staging => 'https://staging.thera.example/api/v1',
      AppEnvironment.production => 'https://thera.dr-bike.shop/public/api/v1',
    };
  }
}
