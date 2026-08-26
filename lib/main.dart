import 'core/config/app_config.dart';
import 'main_common.dart';

void main() async {
  // Default to production environment if main.dart is run directly
  AppConfig.initialize(
    environment: Environment.production,
    appName: 'Rentiko',
    baseUrl: 'https://api.myrentiko.com',
  );

  mainCommon();
}
