import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import '../../../controller/verification_controller.dart';

Future<bool?> showVerificationDiscardDialog({
  required BuildContext context,
  required VerificationController ctrl,
  required bool isWarehouse,
}) {
  HapticFeedback.lightImpact();

  final verifiedCount = ctrl.newlyVerifiedCount;
  if (verifiedCount <= 0) {
    return Future.value(true);
  }

  final siteName = ctrl.workspace.value?.site.name ?? '';
  final okCount = ctrl.sessionOkCount;
  final damagedCount = ctrl.sessionDamagedCount;
  final missingCount = ctrl.sessionMissingCount;

  final titleText = isWarehouse
      ? 'Discard Warehouse Verification?'
      : 'Discard Site Verification?';

  final descriptionText = verifiedCount == 1
      ? 'You have 1 unconfirmed item change. If you leave now, this change will not be saved. (Previously confirmed items are safely saved on the server).'
      : 'You have $verifiedCount unconfirmed item changes. If you leave now, these changes will not be saved. (Previously confirmed items are safely saved on the server).';

  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Warning Avatar
              Container(
                width: 58.w,
                height: 58.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFEF3C7),
                  border: Border.all(
                    color: const Color(0xFFFDE68A),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 32.w,
                    color: const Color(0xFFD97706),
                  ),
                ),
              ),
              16.hBox,

              // Title
              Text(
                titleText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textH1,
                  fontFamily: context.fontBold,
                ),
              ),
              8.hBox,

              // Description
              Text(
                descriptionText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.textMuted,
                  height: 1.4,
                  fontFamily: context.fontRegular,
                ),
              ),
              16.hBox,

              // Info Summary Card with breakdown chips
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: isWarehouse
                            ? const Color(0xFF6B21A8).withValues(alpha: 0.1)
                            : AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(
                        isWarehouse
                            ? Icons.warehouse_rounded
                            : Icons.verified_user_rounded,
                        size: 20.w,
                        color: isWarehouse
                            ? const Color(0xFF6B21A8)
                            : AppColors.primary,
                      ),
                    ),
                    10.wBox,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            siteName.isNotEmpty ? siteName : 'Selected Site',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textH1,
                              fontFamily: context.fontBold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          4.hBox,
                          // Status chips
                          Wrap(
                            spacing: 6.w,
                            runSpacing: 4.h,
                            children: [
                              if (okCount > 0)
                                _buildMiniBadge(
                                  label: '$okCount OK',
                                  bgColor: const Color(0xFFDCFCE7),
                                  textColor: const Color(0xFF15803D),
                                ),
                              if (damagedCount > 0)
                                _buildMiniBadge(
                                  label: '$damagedCount Dmg',
                                  bgColor: const Color(0xFFFEF3C7),
                                  textColor: const Color(0xFFB45309),
                                ),
                              if (missingCount > 0)
                                _buildMiniBadge(
                                  label: '$missingCount Miss',
                                  bgColor: const Color(0xFFFEE2E2),
                                  textColor: const Color(0xFFB91C1C),
                                ),
                              if (verifiedCount == 0)
                                Text(
                                  'Unsaved changes',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: AppColors.textMuted,
                                    fontFamily: context.fontRegular,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              20.hBox,

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44.h,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          'Keep Verifying',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            fontFamily: context.fontSemiBold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  12.wBox,
                  Expanded(
                    child: SizedBox(
                      height: 44.h,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          'Yes, Discard',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: context.fontBold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildMiniBadge({
  required String label,
  required Color bgColor,
  required Color textColor,
}) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(4.r),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10.sp,
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
    ),
  );
}

Future<void> handleVerificationBack({
  required BuildContext context,
  required VerificationController ctrl,
  required bool isWarehouse,
}) async {
  if (ctrl.isSubmitting.value) return;

  if (!ctrl.hasUnsavedProgress) {
    if (context.mounted) {
      if (Get.isRegistered<VerificationController>()) {
        Get.delete<VerificationController>(force: true);
      }
      Navigator.of(context).pop();
    }
    return;
  }

  final shouldLeave = await showVerificationDiscardDialog(
    context: context,
    ctrl: ctrl,
    isWarehouse: isWarehouse,
  );

  if (shouldLeave == true && context.mounted) {
    if (Get.isRegistered<VerificationController>()) {
      Get.delete<VerificationController>(force: true);
    }
    Navigator.of(context).pop();
  }
}
