import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../shared/widgets/app_text.dart';
import '../../../../data/models/salary_model.dart';

void showSalaryRequestDetailsSheet(BuildContext context, SalaryRequestModel request) {
  Get.bottomSheet(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    Container(
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: request.statusBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          request.statusIcon,
                          color: request.statusColor,
                          size: 20.w,
                        ),
                      ),
                      10.wBox,
                      AppText(
                        'Request Details',
                        size: 18,
                        weight: FontWeight.w700,
                        family: context.fontBold,
                        color: AppColors.textH1,
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              16.hBox,

              // Amount Hero Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      request.statusColor.withValues(alpha: 0.12),
                      request.statusColor.withValues(alpha: 0.04),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: request.statusColor.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          'Requested Amount',
                          size: 12,
                          color: AppColors.textMuted,
                          family: context.fontRegular,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: request.statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            request.statusLabel,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontFamily: context.fontBold,
                              color: request.statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    6.hBox,
                    AppText(
                      request.formattedAmount,
                      size: 28,
                      weight: FontWeight.w800,
                      family: context.fontBold,
                      color: AppColors.textH1,
                    ),
                  ],
                ),
              ),
              20.hBox,

              // Details List
              _DetailRow(
                icon: Icons.calendar_today_rounded,
                label: 'Requested Date',
                value: request.displayDate,
              ),

              if (request.note != null && request.note!.isNotEmpty) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.notes_rounded,
                  label: 'Note',
                  value: request.note!,
                ),
              ],

              if (request.displayApprovedAt != null) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.verified_rounded,
                  label: 'Approved At',
                  value: request.displayApprovedAt!,
                  iconColor: const Color(0xFF10B981),
                ),
              ],

              if (request.paymentId != null && request.paymentId!.isNotEmpty) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.receipt_long_rounded,
                  label: 'Payment ID',
                  value: request.paymentId!,
                  iconColor: AppColors.primary,
                ),
              ],

              if (request.paymentStatus != null && request.paymentStatus!.isNotEmpty) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.info_outline_rounded,
                  label: 'Payment Status',
                  value: request.paymentStatus!.toUpperCase(),
                ),
              ],

              if (request.displayRejectedAt != null) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.cancel_outlined,
                  label: 'Rejected At',
                  value: request.displayRejectedAt!,
                  iconColor: const Color(0xFFEF4444),
                ),
              ],

              if (request.rejectionReason != null && request.rejectionReason!.isNotEmpty) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.warning_amber_rounded,
                  label: 'Rejection Reason',
                  value: request.rejectionReason!,
                  iconColor: const Color(0xFFEF4444),
                ),
              ],

              if (request.displayCancelledAt != null) ...[
                12.hBox,
                _DetailRow(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'Cancelled At',
                  value: request.displayCancelledAt!,
                ),
              ],

              12.hBox,
              _DetailRow(
                icon: Icons.tag_rounded,
                label: 'Request ID',
                value: request.id,
              ),

              24.hBox,

              // Close Button
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textH1,
                    side: const BorderSide(color: AppColors.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: AppText(
                    'Close',
                    size: 14,
                    weight: FontWeight.w600,
                    family: context.fontSemiBold,
                    color: AppColors.textH1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.w, color: iconColor ?? AppColors.textMuted),
          12.wBox,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  label,
                  size: 11,
                  color: AppColors.textMuted,
                  family: context.fontRegular,
                ),
                3.hBox,
                AppText(
                  value,
                  size: 13,
                  weight: FontWeight.w600,
                  family: context.fontSemiBold,
                  color: AppColors.textH1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
