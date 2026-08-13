import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
                    36.hBox,

                    // Segmented Login Type Toggle Tab (Email / Phone)
                    Obx(
                      () => Container(
                        padding: EdgeInsets.all(4.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => ctrl.setLoginType(LoginType.email),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  decoration: BoxDecoration(
                                    color: ctrl.selectedLoginType.value == LoginType.email
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9.r),
                                    boxShadow: ctrl.selectedLoginType.value == LoginType.email
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : [],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.email_outlined,
                                        size: 16.w,
                                        color: ctrl.selectedLoginType.value == LoginType.email
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                      ),
                                      6.wBox,
                                      AppText(
                                        'Email',
                                        size: 14,
                                        weight: ctrl.selectedLoginType.value == LoginType.email
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: ctrl.selectedLoginType.value == LoginType.email
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                        family: ctrl.selectedLoginType.value == LoginType.email
                                            ? context.fontSemiBold
                                            : context.fontRegular,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => ctrl.setLoginType(LoginType.phone),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  decoration: BoxDecoration(
                                    color: ctrl.selectedLoginType.value == LoginType.phone
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9.r),
                                    boxShadow: ctrl.selectedLoginType.value == LoginType.phone
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            )
                                          ]
                                        : [],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.phone_android_rounded,
                                        size: 16.w,
                                        color: ctrl.selectedLoginType.value == LoginType.phone
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                      ),
                                      6.wBox,
                                      AppText(
                                        'Phone Number',
                                        size: 14,
                                        weight: ctrl.selectedLoginType.value == LoginType.phone
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: ctrl.selectedLoginType.value == LoginType.phone
                                            ? AppColors.primary
                                            : AppColors.textMuted,
                                        family: ctrl.selectedLoginType.value == LoginType.phone
                                            ? context.fontSemiBold
                                            : context.fontRegular,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    20.hBox,

                    // Identifier Field (Email or Phone Number)
                    Obx(
                      () => AppTextField(
                        key: ValueKey(ctrl.selectedLoginType.value),
                        controller: ctrl.identifierController,
                        hint: ctrl.selectedLoginType.value == LoginType.email
                            ? 'Enter your Email Id'
                            : 'Enter 10-digit mobile number',
                        keyboardType: ctrl.selectedLoginType.value == LoginType.email
                            ? TextInputType.emailAddress
                            : TextInputType.phone,
                        bgColor: Colors.transparent,
                        borderClr: const Color(0xFFE5E7EB),
                        inputFormatters: ctrl.selectedLoginType.value == LoginType.phone
                            ? [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ]
                            : null,
                        prefixIcon: ctrl.selectedLoginType.value == LoginType.email
                            ? Icon(
                                Icons.email_outlined,
                                color: AppColors.textMuted,
                                size: 20.w,
                              )
                            : Container(
                                padding: EdgeInsets.symmetric(horizontal: 12.w),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppText(
                                      '🇮🇳 +91',
                                      size: 14,
                                      weight: FontWeight.w600,
                                      color: AppColors.textH1,
                                      family: context.fontSemiBold,
                                    ),
                                    8.wBox,
                                    Container(
                                      width: 1.w,
                                      height: 20.h,
                                      color: const Color(0xFFE5E7EB),
                                    ),
                                  ],
                                ),
                              ),
                        validator: ctrl.validateIdentifier,
                      ),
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
