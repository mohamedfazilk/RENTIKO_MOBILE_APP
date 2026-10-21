import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';
import '../../../controller/verification_controller.dart';

/// Shows an immediate warning / confirmation dialog before saving an item's verdict to the API.
Future<bool?> showVerificationItemConfirmDialog({
  required BuildContext context,
  required VerificationController ctrl,
  required ItemVerdict verdict,
  required VerdictResult result,
  int? quantity,
  String? damageDescription,
  List<String>? photoPaths,
}) {
  HapticFeedback.lightImpact();

  final Color themeColor;
  final IconData iconData;
  final String titleText;
  final String confirmBtnText;

  switch (result) {
    case VerdictResult.ok:
      themeColor = const Color(0xFF16A34A);
      iconData = Icons.check_circle_outline_rounded;
      titleText = 'Confirm OK Verdict';
      confirmBtnText = 'Confirm OK';
      break;
    case VerdictResult.damaged:
      themeColor = const Color(0xFFD97706);
      iconData = Icons.warning_amber_rounded;
      titleText = 'Confirm Damaged Item';
      confirmBtnText = 'Confirm Damage';
      break;
    case VerdictResult.missing:
      themeColor = const Color(0xFFDC2626);
      iconData = Icons.cancel_outlined;
      titleText = 'Confirm Missing Item';
      confirmBtnText = 'Confirm Missing';
      break;
  }

  final targetQty = quantity ??
      (result == VerdictResult.damaged
          ? (verdict.damagedQty.value > 0 ? verdict.damagedQty.value : verdict.totalQty)
          : (result == VerdictResult.missing
              ? (verdict.missingQty.value > 0 ? verdict.missingQty.value : verdict.totalQty)
              : (verdict.okQty.value > 0 ? verdict.okQty.value : verdict.totalQty)));

  final isSubmitting = false.obs;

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
          padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header Icon Avatar
              Container(
                width: 56.w,
                height: 56.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: themeColor.withValues(alpha: 0.12),
                  border: Border.all(
                    color: themeColor.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(iconData, size: 28.w, color: themeColor),
                ),
              ),
              14.hBox,

              // Title
              AppText(
                titleText,
                size: 17,
                weight: FontWeight.w700,
                family: context.fontBold,
                color: AppColors.textH1,
                align: TextAlign.center,
              ),
              6.hBox,

              // Warning / Notice
              AppText(
                'This will immediately update and save this item\'s status to the server.',
                size: 13,
                color: AppColors.textCaption,
                family: context.fontRegular,
                align: TextAlign.center,
              ),
              16.hBox,

              // Product Info Box
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      verdict.item.name,
                      size: 14,
                      weight: FontWeight.w700,
                      family: context.fontBold,
                      color: AppColors.textH1,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    6.hBox,
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        if (verdict.displayCode.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4.r),
                              border: Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Text(
                              verdict.displayCode,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: themeColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            verdict.item.kind.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: themeColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4.r),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            'Qty: $targetQty',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textH2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (result == VerdictResult.damaged &&
                        damageDescription != null &&
                        damageDescription.trim().isNotEmpty) ...[
                      8.hBox,
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6.r),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          'Damage: ${damageDescription.trim()}',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: const Color(0xFF92400E),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              20.hBox,

              // Action Buttons
              Obx(() {
                final submitting = isSubmitting.value;
                return Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44.h,
                        child: OutlinedButton(
                          onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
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
                          onPressed: submitting
                              ? null
                              : () async {
                                  isSubmitting.value = true;
                                  final success = await ctrl.verifySingleItem(
                                    verdict: verdict,
                                    result: result,
                                    okQty: result == VerdictResult.ok ? targetQty : null,
                                    damagedQty: result == VerdictResult.damaged ? targetQty : null,
                                    damageDescription: damageDescription,
                                    missingQty: result == VerdictResult.missing ? targetQty : null,
                                    photoPaths: photoPaths,
                                  );
                                  isSubmitting.value = false;
                                  if (ctx.mounted) {
                                    Navigator.of(ctx).pop(success);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                          ),
                          child: submitting
                              ? SizedBox(
                                  width: 18.w,
                                  height: 18.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  confirmBtnText,
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}
