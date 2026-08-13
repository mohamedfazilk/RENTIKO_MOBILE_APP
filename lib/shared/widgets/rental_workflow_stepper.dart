import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/extensions/localization_extension.dart';
import '../../core/extensions/margin_ext.dart';
import '../../core/theme/colors.dart';

class RentalWorkflowStepper extends StatelessWidget {
  /// currentStep:
  /// 1 = Load-Out
  /// 2 = Site Verification
  /// 3 = Warehouse Verification
  final int currentStep;

  const RentalWorkflowStepper({
    super.key,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Row(
          children: [
            _buildStepItem(
              context,
              stepNumber: 1,
              title: 'Load-Out',
              isCompleted: currentStep > 1,
              isActive: currentStep == 1,
            ),
            _buildChevron(),
            _buildStepItem(
              context,
              stepNumber: 2,
              title: 'Site Verification',
              isCompleted: currentStep > 2,
              isActive: currentStep == 2,
            ),
            _buildChevron(),
            _buildStepItem(
              context,
              stepNumber: 3,
              title: 'Warehouse Verification',
              isCompleted: currentStep > 3,
              isActive: currentStep == 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepItem(
    BuildContext context, {
    required int stepNumber,
    required String title,
    required bool isCompleted,
    required bool isActive,
  }) {
    if (isActive) {
      // Active pill style matching web blue/purple badge
      final activeColor = currentStep == 3
          ? const Color(0xFF2563EB)
          : AppColors.primary;

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: activeColor,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 14.w, color: Colors.white),
            5.wBox,
            Text(
              title,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontFamily: context.fontBold,
              ),
            ),
          ],
        ),
      );
    }

    // Inactive step matching web (circle number + grey label)
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18.w,
          height: 18.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFF3F4F6),
            border: Border.all(
              color: isCompleted
                  ? const Color(0xFF86EFAC)
                  : const Color(0xFFE5E7EB),
              width: 1,
            ),
          ),
          child: Center(
            child: isCompleted
                ? Icon(
                    Icons.check,
                    size: 11.w,
                    color: const Color(0xFF16A34A),
                  )
                : Text(
                    '$stepNumber',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF9CA3AF),
                      fontFamily: context.fontBold,
                    ),
                  ),
          ),
        ),
        5.wBox,
        Text(
          title,
          style: TextStyle(
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w500,
            color: isCompleted
                ? const Color(0xFF374151)
                : const Color(0xFF9CA3AF),
            fontFamily: isCompleted
                ? context.fontSemiBold
                : context.fontRegular,
          ),
        ),
      ],
    );
  }

  Widget _buildChevron() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Icon(
        Icons.chevron_right_rounded,
        size: 16.w,
        color: const Color(0xFFD1D5DB),
      ),
    );
  }
}
