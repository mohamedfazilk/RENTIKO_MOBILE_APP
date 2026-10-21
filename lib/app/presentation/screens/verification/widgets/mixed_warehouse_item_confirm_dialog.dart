import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'package:rentiko/core/theme/colors.dart';
import 'package:rentiko/shared/widgets/app_text.dart';

import '../../../controller/mixed_warehouse_controller.dart';
import '../../../controller/verification_controller.dart' show VerdictResult;

/// Shows an immediate warning / confirmation dialog before receiving a single item
/// into the warehouse and saving it to the server API immediately.
Future<bool?> showMixedWarehouseItemConfirmDialog({
  required BuildContext context,
  required MixedWarehouseController ctrl,
  required ReceiveLine line,
  required VerdictResult verdict,
  int? quantity,
  String? damageDescription,
  List<String>? photoPaths,
}) {
  HapticFeedback.lightImpact();

  final Color themeColor;
  final IconData iconData;
  final String titleText;
  final String confirmBtnText;

  switch (verdict) {
    case VerdictResult.ok:
      themeColor = const Color(0xFF16A34A);
      iconData = Icons.check_circle_outline_rounded;
      titleText = 'Confirm OK Receipt';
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
      (verdict == VerdictResult.damaged
          ? (line.damagedQty.value > 0 ? line.damagedQty.value : (line.countable ? line.quantity.value : 1))
          : (line.countable ? line.quantity.value : 1));

  final isSubmitting = false.obs;
  final siteName = line.site.value?.siteName ?? 'Unknown Site';
  final displayCode = (line.unitCode != null && line.unitCode!.isNotEmpty)
      ? line.unitCode!
      : line.code;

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
                'This will immediately receive and save this item into the warehouse on the server.',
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
                      line.name,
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
                        if (displayCode.isNotEmpty)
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
                              displayCode,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF6B21A8),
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
                            line.kind.toUpperCase(),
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
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            siteName,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6B21A8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (verdict == VerdictResult.damaged &&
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
                                  final success = await ctrl.receiveSingleLine(
                                    line: line,
                                    verdict: verdict,
                                    quantity: verdict == VerdictResult.ok ? targetQty : null,
                                    damagedQuantity: verdict == VerdictResult.damaged ? targetQty : null,
                                    damageDescription: damageDescription,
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
