import 'dart:developer';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/dialog/app_snackbar.dart';
import '../../../../core/storage/shared_pref.dart';
import '../../data/models/user_model.dart';
import '../../data/services/api.dart';
import '../../data/services/urls.dart';
import 'home_controller.dart';

class ProfileController extends GetxController {
  final Api _api = Api();

  // ── Form Controllers ───────────────────────────────────────────────────────
  final nameCtrl = TextEditingController();
  final mobileCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final orgRoleCtrl = TextEditingController();
  final placeCtrl = TextEditingController();
  final manualPasswordCtrl = TextEditingController();

  final formKey = GlobalKey<FormState>();

  // ── State ──────────────────────────────────────────────────────────────────
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxString userId = ''.obs;
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);

  // ── Password Mode: 'keep', 'generate', 'manual' ───────────────────────────
  final RxString passwordMode = 'keep'.obs;
  final RxString generatedPassword = ''.obs;
  final RxBool obscureManualPassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    isLoading.value = true;
    try {
      final id = await SharedPref.getUserId() ?? '';
      userId.value = id;

      final storedName = await SharedPref.getUserName() ?? '';
      final storedEmail = await SharedPref.getUserEmail() ?? '';
      final storedMobile = await SharedPref.getUserMobile() ?? '';
      final storedOrgRole = await SharedPref.getUserOrgRole() ?? '';
      final storedPlace = await SharedPref.getUserPlace() ?? '';

      nameCtrl.text = storedName;
      emailCtrl.text = storedEmail;
      mobileCtrl.text = storedMobile;
      orgRoleCtrl.text = storedOrgRole;
      placeCtrl.text = storedPlace;

      if (id.isNotEmpty) {
        final response = await _api.call(
          endPoint: '$getUsersUrl/$id',
          method: Method.get,
          isShowToast: false,
        );

        if (response.success && response.data != null) {
          final u = UserModel.fromJson(
            response.data is Map<String, dynamic>
                ? response.data
                : <String, dynamic>{},
          );
          currentUser.value = u;
          nameCtrl.text = u.name;
          emailCtrl.text = u.email;
          if (u.mobile != null) mobileCtrl.text = u.mobile!;
          if (u.orgRole != null) orgRoleCtrl.text = u.orgRole!;
          if (u.place != null) placeCtrl.text = u.place!;
        }
      }
    } catch (e) {
      log('Error loading profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void setPasswordMode(String mode) {
    passwordMode.value = mode;
    if (mode == 'generate') {
      generateRandomPassword();
    }
  }

  void generateRandomPassword() {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = math.Random.secure();
    final pass = List.generate(
      12,
      (index) => chars[rand.nextInt(chars.length)],
    ).join();
    generatedPassword.value = pass;
  }

  Future<bool> saveProfile() async {
    if (!formKey.currentState!.validate()) return false;

    isSaving.value = true;
    try {
      final name = nameCtrl.text.trim();
      final mobile = mobileCtrl.text.trim();
      final email = emailCtrl.text.trim();
      final orgRole = orgRoleCtrl.text.trim();
      final place = placeCtrl.text.trim();

      final payload = <String, dynamic>{
        'name': name,
        'mobile': mobile,
        'email': email.isEmpty ? null : email,
        'orgRole': orgRole.isEmpty ? null : orgRole,
        'place': place.isEmpty ? null : place,
      };

      if (passwordMode.value == 'generate') {
        payload['password'] = generatedPassword.value;
      } else if (passwordMode.value == 'manual') {
        final manualPass = manualPasswordCtrl.text.trim();
        if (manualPass.length < 8) {
          showToast(
            'Password must be at least 8 characters long',
            isError: true,
          );
          isSaving.value = false;
          return false;
        }
        payload['password'] = manualPass;
      }

      log('📤 Updating profile payload: $payload');

      final targetId = userId.value.isNotEmpty
          ? userId.value
          : (currentUser.value?.id ?? '');

      final response = await _api.call(
        endPoint: '$getUsersUrl/$targetId',
        method: Method.patch,
        body: payload,
        isShowToast: true,
      );

      if (response.success) {
        showToast('Profile updated successfully!');
        await SharedPref.setUserInfo(
          name: name,
          email: email,
          id: targetId,
          mobile: mobile,
          orgRole: orgRole,
          place: place,
        );

        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().userName.value = name;
        }

        return true;
      } else {
        showToast(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to update profile',
          isError: true,
        );
        return false;
      }
    } catch (e) {
      log('Error updating profile: $e');
      showToast('An error occurred while updating profile', isError: true);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    mobileCtrl.dispose();
    emailCtrl.dispose();
    orgRoleCtrl.dispose();
    placeCtrl.dispose();
    manualPasswordCtrl.dispose();
    super.onClose();
  }
}
