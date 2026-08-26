import 'core/config/app_config.dart';
import 'main_common.dart';

void main() async {
  AppConfig.initialize(
    environment: Environment.production,
    appName: 'Rentiko',
    baseUrl: 'https://api.myrentiko.com',
  );

  mainCommon();
}
