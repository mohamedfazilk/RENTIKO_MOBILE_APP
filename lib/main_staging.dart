import 'core/config/app_config.dart';
import 'main_common.dart';

void main() async {
  AppConfig.initialize(
    environment: Environment.staging,
    appName: 'Rentiko Staging',
    baseUrl: 'https://staging-api.myrentiko.com',
  );

  mainCommon();
}
