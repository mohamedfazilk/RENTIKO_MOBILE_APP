import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../routes/app_routes.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Wait for splash animation (2.5 seconds)
    await Future.delayed(const Duration(milliseconds: 2500));

    final hasToken = await SharedPref.hasToken();
    if (hasToken) {
      Get.offAllNamed(AppRoutes.home);
    } else {
      Get.offAllNamed(AppRoutes.login);
    }
  }
}
