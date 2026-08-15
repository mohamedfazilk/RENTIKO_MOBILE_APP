import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import '../../../controller/profile_controller.dart';

void showAccountDetailsSheet(BuildContext context) {
  final ctrl = Get.put(ProfileController());

  Get.bottomSheet(
    Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Top Header ────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 16.w, 12.h),
              child: Row(
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                        size: 24.w,
                      ),
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Account Details',
                          size: 17,
                          weight: FontWeight.w700,
                          family: context.fontBold,
                          color: AppColors.textH1,
                        ),
                        2.hBox,
                        AppText(
                          'Update your details & login credentials',
                          size: 11.5,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.textMuted,
                      size: 22.w,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // ── Scrollable Form ───────────────────────────────────────────
            Expanded(
              child: Obx(() {
                if (ctrl.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
                  physics: const BouncingScrollPhysics(),
                  child: Form(
                    key: ctrl.formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Full Name
                        _FormFieldLabel(label: 'Full name *'),
                        6.hBox,
                        TextFormField(
                          controller: ctrl.nameCtrl,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Full name is required';
                            }
                            return null;
                          },
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.textH1,
                            fontFamily: context.fontMedium,
                          ),
                          decoration: _buildInputDecoration(
                            context,
                            hint: 'Enter your full name',
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                        14.hBox,

                        // Mobile Number
                        _FormFieldLabel(label: 'Mobile number *'),
                        6.hBox,
                        TextFormField(
                          controller: ctrl.mobileCtrl,
                          keyboardType: TextInputType.phone,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          validator: (v) {
                            final clean = (v ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            if (clean.length < 10) {
                              return 'Valid mobile number is required';
                            }
                            return null;
                          },
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.textH1,
                            fontFamily: context.fontMedium,
                          ),
                          decoration: _buildInputDecoration(
                            context,
                            hint: 'Enter 10-digit mobile number',
                            icon: Icons.phone_outlined,
                          ),
                        ),
                        4.hBox,
                        Text(
                          'This is your login ID.',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColors.textCaption,
                            fontFamily: context.fontRegular,
                          ),
                        ),
                        14.hBox,

                        // Email Address (Optional)
                        _FormFieldLabel(label: 'Email address (optional)'),
                        6.hBox,
                        TextFormField(
                          controller: ctrl.emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.textH1,
                            fontFamily: context.fontMedium,
                          ),
                          decoration: _buildInputDecoration(
                            context,
                            hint: 'e.g. anjali@example.com',
                            icon: Icons.mail_outline_rounded,
                          ),
                        ),
                        14.hBox,

                        // Job Title (Optional)
                        _FormFieldLabel(label: 'Job title (optional)'),
                        6.hBox,
                        TextFormField(
                          controller: ctrl.orgRoleCtrl,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.textH1,
                            fontFamily: context.fontMedium,
                          ),
                          decoration: _buildInputDecoration(
                            context,
                            hint: 'e.g. Sound Engineer, Supervisor',
                            icon: Icons.badge_outlined,
                          ),
                        ),
                        14.hBox,

                        // Place (Optional)
                        _FormFieldLabel(label: 'Place (optional)'),
                        6.hBox,
                        TextFormField(
                          controller: ctrl.placeCtrl,
                          onTapOutside: (_) =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: AppColors.textH1,
                            fontFamily: context.fontMedium,
                          ),
                          decoration: _buildInputDecoration(
                            context,
                            hint: 'e.g. Calicut, POOZYIKUTH',
                            icon: Icons.location_on_outlined,
                          ),
                        ),
                        18.hBox,

                        // ── Password Section Box ──────────────────────────────
                        Container(
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textH1,
                                  fontFamily: context.fontBold,
                                ),
                              ),
                              10.hBox,

                              // Password Mode Segmented Control
                              Obx(() {
                                final mode = ctrl.passwordMode.value;
                                return Container(
                                  padding: EdgeInsets.all(3.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10.r),
                                    border: Border.all(
                                      color: AppColors.divider,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      _SegmentTab(
                                        label: 'Keep current',
                                        isSelected: mode == 'keep',
                                        onTap: () =>
                                            ctrl.setPasswordMode('keep'),
                                      ),
                                      _SegmentTab(
                                        label: 'Generate',
                                        isSelected: mode == 'generate',
                                        onTap: () =>
                                            ctrl.setPasswordMode('generate'),
                                      ),
                                      _SegmentTab(
                                        label: 'Set manually',
                                        isSelected: mode == 'manual',
                                        onTap: () =>
                                            ctrl.setPasswordMode('manual'),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              12.hBox,

                              // Mode-specific Password inputs
                              Obx(() {
                                final mode = ctrl.passwordMode.value;
                                if (mode == 'generate') {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Generated password',
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          color: AppColors.textMuted,
                                          fontFamily: context.fontMedium,
                                        ),
                                      ),
                                      6.hBox,
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12.w,
                                          vertical: 8.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            8.r,
                                          ),
                                          border: Border.all(
                                            color: AppColors.divider,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: SelectableText(
                                                ctrl.generatedPassword.value,
                                                style: TextStyle(
                                                  fontSize: 13.5.sp,
                                                  fontWeight: FontWeight.w700,
                                                  fontFamily:
                                                      context.fontSemiBold,
                                                  color: AppColors.textH1,
                                                  letterSpacing: 1.1,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                Icons.copy_rounded,
                                                size: 18.w,
                                                color: AppColors.textMuted,
                                              ),
                                              tooltip: 'Copy',
                                              onPressed: () {
                                                Clipboard.setData(
                                                  ClipboardData(
                                                    text: ctrl
                                                        .generatedPassword
                                                        .value,
                                                  ),
                                                );
                                                Get.snackbar(
                                                  'Copied',
                                                  'Password copied to clipboard',
                                                  snackPosition:
                                                      SnackPosition.BOTTOM,
                                                  duration: const Duration(
                                                    seconds: 2,
                                                  ),
                                                );
                                              },
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                Icons.refresh_rounded,
                                                size: 18.w,
                                                color: AppColors.primary,
                                              ),
                                              tooltip: 'Generate new',
                                              onPressed: () =>
                                                  ctrl.generateRandomPassword(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                } else if (mode == 'manual') {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'New password',
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          color: AppColors.textMuted,
                                          fontFamily: context.fontMedium,
                                        ),
                                      ),
                                      6.hBox,
                                      Obx(
                                        () => TextFormField(
                                          controller: ctrl.manualPasswordCtrl,
                                          onTapOutside: (_) => FocusManager
                                              .instance
                                              .primaryFocus
                                              ?.unfocus(),
                                          obscureText:
                                              ctrl.obscureManualPassword.value,
                                          style: TextStyle(
                                            fontSize: 13.5.sp,
                                            color: AppColors.textH1,
                                          ),
                                          decoration: InputDecoration(
                                            hintText:
                                                'At least 8 characters...',
                                            hintStyle: TextStyle(
                                              fontSize: 12.5.sp,
                                              color: AppColors.textCaption,
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  horizontal: 12.w,
                                                  vertical: 10.h,
                                                ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.r),
                                              borderSide: const BorderSide(
                                                color: AppColors.divider,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.r),
                                              borderSide: const BorderSide(
                                                color: AppColors.divider,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.r),
                                              borderSide: const BorderSide(
                                                color: AppColors.primary,
                                                width: 1.5,
                                              ),
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                ctrl.obscureManualPassword.value
                                                    ? Icons.visibility_off
                                                    : Icons.visibility,
                                                size: 18.w,
                                                color: AppColors.textMuted,
                                              ),
                                              onPressed: () => ctrl
                                                  .obscureManualPassword
                                                  .toggle(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }
                                return Text(
                                  'Current password will remain unchanged.',
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: AppColors.textMuted,
                                    fontStyle: FontStyle.italic,
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            // ── Bottom Action Buttons ─────────────────────────────────────
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: AppColors.textH2,
                          fontFamily: context.fontSemiBold,
                        ),
                      ),
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: Obx(() {
                      final isSaving = ctrl.isSaving.value;
                      return ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final success = await ctrl.saveProfile();
                                if (success) {
                                  Get.back();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 13.h),
                        ),
                        child: isSaving
                            ? SizedBox(
                                width: 20.w,
                                height: 20.w,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: context.fontBold,
                                ),
                              ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

class _FormFieldLabel extends StatelessWidget {
  const _FormFieldLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textH1,
        fontFamily: context.fontSemiBold,
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: 7.h),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8.r),
            border: isSelected
                ? Border.all(color: AppColors.primary, width: 1.2)
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
                fontFamily: isSelected ? context.fontBold : context.fontRegular,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _buildInputDecoration(
  BuildContext context, {
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      fontSize: 12.5.sp,
      color: AppColors.textCaption,
      fontFamily: context.fontRegular,
    ),
    prefixIcon: Icon(icon, size: 18.w, color: AppColors.textMuted),
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.divider),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.divider),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}
