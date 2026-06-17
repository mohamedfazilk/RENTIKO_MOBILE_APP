import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../../../core/extensions/margin_ext.dart';
import '../../../../core/theme/colors.dart';
import '../../../../shared/widgets/app_primary_btn.dart';
import '../../../../shared/widgets/app_text.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../controller/login_controller.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(LoginController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Form(
                key: ctrl.formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    60.hBox,
                    AppText(
                      'Welcome Back! 👋',
                      size: 28,
                      color: AppColors.textH1,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                    ),
                    8.hBox,
                    AppText(
                      'Or just getting started? Either way, you\'re\nin the right place.',
                      size: 14,
                      color: AppColors.textMuted,
                      family: context.fontRegular,
                      height: 1.5,
                    ),
                    48.hBox,

                    // Email Field
                    AppTextField(
                      controller: ctrl.emailController,
                      hint: 'Enter your Email Id',
                      keyboardType: TextInputType.emailAddress,
                      bgColor: Colors.transparent,
                      borderClr: const Color(
                        0xFFE5E7EB,
                      ), // Fallback for missing inputFieldBorderClr
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!GetUtils.isEmail(value)) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    16.hBox,

                    // Password Field
                    Obx(
                      () => AppTextField(
                        controller: ctrl.passwordController,
                        hint: 'Enter your password',
                        obscureText: ctrl.obscurePassword.value,
                        maxLines: 1,
                        bgColor: Colors.transparent,
                        borderClr: const Color(
                          0xFFE5E7EB,
                        ), // Fallback for missing inputFieldBorderClr
                        suffixIcon: IconButton(
                          icon: Icon(
                            ctrl.obscurePassword.value
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textMuted,
                            size: 20.w,
                          ),
                          onPressed: ctrl.togglePasswordVisibility,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                    ),
                    32.hBox,

                    // Login Button
                    Obx(
                      () => AppPrimaryBtn(
                        text: 'Login',
                        onPressed: ctrl.isLoading.value ? null : ctrl.login,
                        backgroundColor: AppColors.primary,
                        txtClr: Colors.white,
                        width: double.infinity,
                        minHeight: 52,
                        borderRadius: 12,
                        fontSize: 16,
                      ),
                    ),

                    24.hBox,
                    Center(
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontFamily: context.fontRegular,
                            color: AppColors.textMuted,
                            height: 1.5,
                          ),
                          children: [
                            const TextSpan(
                              text: 'By continuing, you agree to our ',
                            ),
                            TextSpan(
                              text: 'Terms of Use\n',
                              style: TextStyle(
                                color: AppColors.textH1,
                                fontFamily: context.fontSemiBold,
                              ),
                            ),
                            const TextSpan(text: '& '),
                            TextSpan(
                              text: 'privacy policy',
                              style: TextStyle(
                                color: AppColors.textH1,
                                fontFamily: context.fontSemiBold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Loading Overlay
          Obx(() {
            if (!ctrl.isLoading.value) return const SizedBox.shrink();
            return Container(
              color: Colors.white.withValues(
                alpha: 0.6,
              ), // Semi-transparent overlay
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 32.w,
                    vertical: 24.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppColors.primary),
                      20.hBox,
                      AppText(
                        'Logging in...',
                        size: 15,
                        color: AppColors.textH1,
                        weight: FontWeight.w600,
                        family: context.fontSemiBold,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
