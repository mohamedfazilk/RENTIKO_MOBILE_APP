import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/extensions/localization_extension.dart';
import '../../controller/splash_controller.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(SplashController());

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.5 + (0.5 * value),
              child: Opacity(
                opacity: value.clamp(0.0, 1.0),
                child: child,
              ),
            );
          },
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Rent',
                  style: TextStyle(
                    fontSize: 48.sp,
                    fontFamily: context.fontBold,
                    color: AppColors.textH1,
                    letterSpacing: -1,
                  ),
                ),
                TextSpan(
                  text: 'iko',
                  style: TextStyle(
                    fontSize: 48.sp,
                    fontFamily: context.fontBold,
                    color: AppColors.primary,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
