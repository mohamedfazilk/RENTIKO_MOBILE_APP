import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../data/models/login_response_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../routes/app_routes.dart';
import '../../../../core/dialog/app_snackbar.dart';

class LoginController extends GetxController {
  final Api _api = Api();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  final RxBool isLoading = false.obs;
  final RxBool obscurePassword = true.obs;

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;

    try {
      final response = await _api.call(
        endPoint: loginUrl,
        method: Method.post,
        body: {
          'identifier': emailController.text.trim(),
          'password': passwordController.text,
        },
        isShowToast: true,
      );

      if (response.success && response.data != null) {
        try {
          final loginData = LoginResponseModel.fromJson(response.data);

          // Save token and user info
          await SharedPref.setToken(loginData.accessToken);
          await SharedPref.setUserInfo(
            name: loginData.user.name,
            email: loginData.user.email,
            id: loginData.user.id,
          );

          Get.offAllNamed(AppRoutes.home);
        } catch (e) {
          showToast('Failed to parse user data', isError: true);
        }
      }
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
