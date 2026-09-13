import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../shared/widgets/app_text.dart';
import '../../../controller/salary_controller.dart';

void showRequestPayoutSheet(BuildContext context, SalaryController ctrl) {
  ctrl.resetRequestForm();

  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: ctrl.requestFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 44.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  16.hBox,

                  // Header Row
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.payments_rounded,
                          color: const Color(0xFF10B981),
                          size: 22.w,
                        ),
                      ),
                      12.wBox,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Request Salary Payout',
                              size: 18,
                              weight: FontWeight.w700,
                              family: context.fontBold,
                              color: AppColors.textH1,
                            ),
                            2.hBox,
                            AppText(
                              'Submit a payout request to the admin',
                              size: 12,
                              color: AppColors.textMuted,
                              family: context.fontRegular,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                  16.hBox,

                  // Available Balance Banner
                  Obx(() {
                    final unpaid = ctrl.salaryTotals.value?.formattedUnpaid ?? '₹0';
                    final unpaidRupees = ctrl.salaryTotals.value?.unpaidRupees ?? 0;

                    return Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 20.w,
                            color: AppColors.primary,
                          ),
                          10.wBox,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  'Available Unpaid Balance',
                                  size: 11,
                                  color: AppColors.textMuted,
                                  family: context.fontRegular,
                                ),
                                2.hBox,
                                AppText(
                                  unpaid,
                                  size: 15,
                                  weight: FontWeight.w700,
                                  family: context.fontBold,
                                  color: AppColors.textH1,
                                ),
                              ],
                            ),
                          ),
                          if (unpaidRupees > 0)
                            GestureDetector(
                              onTap: () => ctrl.setQuickAmount(unpaidRupees),
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Text(
                                  'Use Max',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontFamily: context.fontSemiBold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                  18.hBox,

                  // Amount Label
                  AppText(
                    'PAYOUT AMOUNT (₹) *',
                    size: 11,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH2,
                    letterSpacing: 0.5,
                  ),
                  8.hBox,

                  // Amount Input
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: TextField(
                      controller: ctrl.amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                      ],
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        fontFamily: context.fontBold,
                        color: AppColors.textH1,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14.w),
                          child: Text(
                            '₹',
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.bold,
                              fontFamily: context.fontBold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        prefixIconConstraints: BoxConstraints(minWidth: 40.w),
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          fontSize: 20.sp,
                          color: AppColors.textCaption,
                          fontFamily: context.fontBold,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      ),
                    ),
                  ),
                  10.hBox,

                  // Quick Suggestion Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _QuickAmountChip(amount: 500, onTap: () => ctrl.setQuickAmount(500)),
                        8.wBox,
                        _QuickAmountChip(amount: 1000, onTap: () => ctrl.setQuickAmount(1000)),
                        8.wBox,
                        _QuickAmountChip(amount: 2000, onTap: () => ctrl.setQuickAmount(2000)),
                        8.wBox,
                        _QuickAmountChip(amount: 5000, onTap: () => ctrl.setQuickAmount(5000)),
                      ],
                    ),
                  ),
                  18.hBox,

                  // Note Label
                  AppText(
                    'NOTE / REASON (OPTIONAL)',
                    size: 11,
                    weight: FontWeight.w700,
                    family: context.fontBold,
                    color: AppColors.textH2,
                    letterSpacing: 0.5,
                  ),
                  8.hBox,

                  // Note Input
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: TextField(
                      controller: ctrl.noteCtrl,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: context.fontRegular,
                        color: AppColors.textH1,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. Advance for personal travel, emergency medical...',
                        hintStyle: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textCaption,
                          fontFamily: context.fontRegular,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                      ),
                    ),
                  ),
                  24.hBox,

                  // Submit Button
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: ElevatedButton(
                        onPressed: ctrl.isSubmitting.value
                            ? null
                            : () => ctrl.submitSalaryRequest(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: ctrl.isSubmitting.value
                            ? SizedBox(
                                width: 22.w,
                                height: 22.w,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.send_rounded, color: Colors.white, size: 18.w),
                                  10.wBox,
                                  AppText(
                                    'Submit Payout Request',
                                    color: Colors.white,
                                    size: 15,
                                    weight: FontWeight.w700,
                                    family: context.fontBold,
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
        ),
      ),
    ),
  );
}

class _QuickAmountChip extends StatelessWidget {
  const _QuickAmountChip({required this.amount, required this.onTap});
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Text(
          '+ ₹${amount.toInt()}',
          style: TextStyle(
            fontSize: 12.sp,
            fontFamily: context.fontSemiBold,
            color: AppColors.textH2,
          ),
        ),
      ),
    );
  }
}
