import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../core/extensions/localization_extension.dart';
import '../../../../../core/extensions/margin_ext.dart';
import '../../../../../core/theme/colors.dart';
import '../../../../../shared/widgets/app_text.dart';

class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
            child: Row(
              children: [
                Icon(icon, size: 18.w, color: AppColors.primary), // Orange
                8.wBox,
                AppText(
                  title,
                  size: 13,
                  color: AppColors.textH1,
                  weight: FontWeight.w700,
                  family: context.fontBold,
                  letterSpacing: 0.5,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.divider),
          Padding(padding: EdgeInsets.all(16.r), child: child),
        ],
      ),
    );
  }
}
