import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../data/models/login_response_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import '../../routes/app_routes.dart';
import '../../../../core/dialog/app_snackbar.dart';

enum LoginType { email, phone }

class LoginController extends GetxController {
  final Api _api = Api();

  final identifierController = TextEditingController();
  final passwordController = TextEditingController();

  // Alias for backward compatibility if needed
  TextEditingController get emailController => identifierController;

  final formKey = GlobalKey<FormState>();

  final Rx<LoginType> selectedLoginType = LoginType.email.obs;
  final RxString selectedCountryCode = '+91'.obs;
  final RxBool isLoading = false.obs;
  final RxBool obscurePassword = true.obs;

  void setLoginType(LoginType type) {
    if (selectedLoginType.value != type) {
      selectedLoginType.value = type;
      identifierController.clear();
    }
  }

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  String? validateIdentifier(String? value) {
    final val = value?.trim() ?? '';
    if (val.isEmpty) {
      return selectedLoginType.value == LoginType.email
          ? 'Please enter your email'
          : 'Please enter your mobile number';
    }

    if (selectedLoginType.value == LoginType.email) {
      if (!GetUtils.isEmail(val)) {
        return 'Please enter a valid email address';
      }
    } else {
      // Phone validation: allow digits (typically 10 digits)
      final cleanPhone = val.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.length < 10 || cleanPhone.length > 13) {
        return 'Please enter a valid 10-digit mobile number';
      }
    }

    return null;
  }

  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    isLoading.value = true;

    try {
      String identifierPayload = identifierController.text.trim();
      if (selectedLoginType.value == LoginType.phone) {
        // Remove non-digit chars
        final digitsOnly = identifierPayload.replaceAll(RegExp(r'\D'), '');
        // If not already starting with country code, send clean number or prefixed number
        identifierPayload = digitsOnly;
      }

      final response = await _api.call(
        endPoint: loginUrl,
        method: Method.post,
        body: {
          'identifier': identifierPayload,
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
            mobile: loginData.user.mobile,
            orgRole: loginData.user.orgRole,
            place: loginData.user.place,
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
    identifierController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
