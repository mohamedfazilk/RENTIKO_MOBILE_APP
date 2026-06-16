import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/extensions/margin_ext.dart';
import 'app_text.dart';
import 'hexColorCode.dart';

// BorderBeam widget (unchanged)
class BorderBeam extends StatefulWidget {
  final Widget child;
  final double duration;
  final double borderWidth;
  final Color colorFrom;
  final Color colorTo;
  final Color staticBorderColor;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  const BorderBeam({
    super.key,
    required this.child,
    this.duration = 15,
    this.borderWidth = 0.5,
    this.colorFrom = const Color(0xFFFFAA40),
    this.colorTo = const Color(0xFF9C40FF),
    this.staticBorderColor = const Color(0xFFCCCCCC),
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.padding = EdgeInsets.zero,
  });

  @override
  BorderBeamState createState() => BorderBeamState();
}

class BorderBeamState extends State<BorderBeam>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(seconds: widget.duration.toInt()),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: BorderBeamPainter(
            progress: _animation.value,
            borderWidth: widget.borderWidth,
            colorFrom: widget.colorFrom,
            colorTo: widget.colorTo,
            staticBorderColor: widget.staticBorderColor,
            borderRadius: widget.borderRadius,
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        );
      },
    );
  }
}

class BorderBeamPainter extends CustomPainter {
  final double progress;
  final double borderWidth;
  final Color colorFrom;
  final Color colorTo;
  final Color staticBorderColor;
  final BorderRadius borderRadius;

  BorderBeamPainter({
    required this.progress,
    required this.borderWidth,
    required this.colorFrom,
    required this.colorTo,
    required this.staticBorderColor,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = borderRadius.toRRect(rect);

    // Draw static border
    final staticPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..color = staticBorderColor;
    canvas.drawRRect(rrect, staticPaint);

    final path = Path()..addRRect(rrect);

    final pathMetrics = path.computeMetrics().first;
    final pathLength = pathMetrics.length;

    // Adjust the animation to prevent the jump
    final animationProgress = progress % 1.0;
    final start = animationProgress * pathLength;
    final end = (start + pathLength / 3) % pathLength;

    Path extractPath;
    if (end > start) {
      extractPath = pathMetrics.extractPath(start, end);
    } else {
      extractPath = pathMetrics.extractPath(start, pathLength);
      extractPath.addPath(pathMetrics.extractPath(0, end), Offset.zero);
    }

    // Calculate gradient start and end points
    final gradientStart =
        pathMetrics.getTangentForOffset(start)?.position ?? Offset.zero;
    final gradientEnd =
        pathMetrics
            .getTangentForOffset((start + pathLength / 4) % pathLength)
            ?.position ??
        Offset.zero;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    paint.shader = ui.Gradient.linear(
      gradientStart,
      gradientEnd,
      [
        colorTo.withValues(alpha: 0.0), // Transparent color for fading effect
        colorTo,
        colorFrom,
      ],
      [0.0, 0.8, 8.0],
    );

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(covariant BorderBeamPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// Updated AppPrimaryBtn with isSuccess and successText
class AppPrimaryBtn extends StatelessWidget {
  const AppPrimaryBtn({
    super.key,
    required this.text,
    this.onPressed,
    this.width,
    this.margin,
    this.isInvertedBtn = false,
    this.backgroundColor,
    this.txtClr,
    this.isLoading = false,
    this.isSuccess = false, // New parameter for success state
    this.isOutlinedBtn = false,
    this.isFullbgColor = false,
    this.icon,
    this.prefixIcon,
    this.fontSize = 16,
    this.minHeight = 45,
    this.borderWidth,
    this.borderWidthAnimation,
    this.padding,
    this.constraints,
    this.borderClr,
    this.colorFrom,
    this.borderRadius,
    this.loadingText,
    this.successText, // New parameter for success text
    this.family,
  });

  final String text;
  final void Function()? onPressed;
  final double? width,
      fontSize,
      borderRadius,
      minHeight,
      borderWidth,
      borderWidthAnimation;
  final EdgeInsetsGeometry? margin;
  final bool isInvertedBtn;
  final Color? backgroundColor, txtClr, borderClr, colorFrom;
  final bool isOutlinedBtn, isFullbgColor, isLoading, isSuccess;
  final Widget? icon, prefixIcon;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final String? family, loadingText, successText;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      constraints: constraints ?? BoxConstraints(minHeight: minHeight!.h),
      width: width?.w ?? double.infinity,
      child: icon != null
          ? (isLoading || isSuccess)
                ? Container(
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(
                        borderRadius ?? 8.0.r,
                      ),
                    ),
                    child: BorderBeam(
                      duration: isLoading
                          ? 2
                          : 4, // Slower animation for success
                      borderWidth: borderWidthAnimation ?? 2.sp,
                      colorFrom: colorFrom ?? Colors.white,
                      colorTo: Colors.white70,
                      staticBorderColor: HexColor("#17817F"),
                      borderRadius: BorderRadius.circular(
                        borderRadius ?? 8.0.r,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 20.w,
                        vertical: 10.h,
                      ),
                      child: isLoading
                          ? AnimatedEllipsis(
                              text: loadingText ?? "Loading...",
                              style: TextStyle(
                                color: txtClr ?? Colors.white,
                                fontSize: fontSize?.sp,
                                fontFamily: family ?? context.fontSemiBold,
                              ),
                            )
                          : BtnText(
                              text: successText ?? "Success",
                              txtClr: txtClr,
                              isInvertedBtn: isInvertedBtn,
                              fontSize: fontSize?.sp,
                              family: family ?? context.fontSemiBold,
                            ),
                    ),
                  )
                : TextButton.icon(
                    onPressed: onPressed,
                    icon: icon!,
                    style: _buildBtnStyle(),
                    label: BtnText(
                      text: text,
                      txtClr: txtClr,
                      isInvertedBtn: isInvertedBtn,
                      fontSize: fontSize?.sp,
                      family: family ?? context.fontSemiBold,
                    ),
                  )
          : (isLoading || isSuccess)
          ? Container(
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(borderRadius ?? 8.0.r),
              ),
              child: BorderBeam(
                duration: isLoading ? 2 : 4, // Slower animation for success
                borderWidth: borderWidthAnimation ?? 2.sp,
                colorFrom: colorFrom ?? Colors.white,
                colorTo: Colors.white70,
                staticBorderColor: HexColor("#17817F"),
                borderRadius: BorderRadius.circular(borderRadius ?? 8.0.r),
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                child: isLoading
                    ? AnimatedEllipsis(
                        text: loadingText ?? "Loading...",
                        style: TextStyle(
                          color: txtClr ?? Colors.white,
                          fontSize: fontSize?.sp,
                          fontFamily: family ?? context.fontSemiBold,
                        ),
                      )
                    : Center(
                        child: BtnText(
                          text: successText ?? "Success",
                          txtClr: txtClr,
                          isInvertedBtn: isInvertedBtn,
                          fontSize: fontSize?.sp,
                          family: family ?? context.fontSemiBold,
                        ),
                      ),
              ),
            )
          : TextButton(
              onPressed: onPressed,
              style: _buildBtnStyle(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BtnText(
                    text: text,
                    txtClr: txtClr,
                    isInvertedBtn: isInvertedBtn,
                    fontSize: fontSize?.sp,
                    family: family ?? context.fontSemiBold,
                  ),
                  prefixIcon != null ? 8.wBox : 0.hBox,
                  prefixIcon ?? 0.hBox,
                ],
              ),
            ),
    );
  }

  ButtonStyle _buildBtnStyle() {
    return TextButton.styleFrom(
      disabledBackgroundColor: backgroundColor?.withValues(alpha: 0.5),
      foregroundColor: Colors.black,
      padding: padding ?? EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
      backgroundColor: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius ?? 8.0),
        side: isOutlinedBtn || borderClr != null
            ? BorderSide(
                color: borderClr ?? backgroundColor!,
                width: borderWidth ?? 2.0,
              )
            : BorderSide.none,
      ),
    );
  }
}

class BtnText extends StatelessWidget {
  const BtnText({
    super.key,
    required this.text,
    required this.txtClr,
    required this.isInvertedBtn,
    required this.fontSize,
    this.family,
  });

  final String text;
  final Color? txtClr;
  final bool isInvertedBtn;
  final double? fontSize;
  final String? family;

  @override
  Widget build(BuildContext context) {
    return AppText(
      text,
      color: txtClr ?? (isInvertedBtn ? HexColor("#1B86EE") : Colors.white),
      family: family ?? context.fontSemiBold,
      size: fontSize,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class AnimatedEllipsis extends StatefulWidget {
  final String text;
  final TextStyle style;

  const AnimatedEllipsis({super.key, required this.text, required this.style});

  @override
  AnimatedEllipsisState createState() => AnimatedEllipsisState();
}

class AnimatedEllipsisState extends State<AnimatedEllipsis>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _dotCount = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 600),
        )..addListener(() {
          setState(() {
            _dotCount = (_controller.value * 4).floor();
          });
        });
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppText(widget.text, style: widget.style),
        SizedBox(
          width: 24.w,
          child: AppText('.' * _dotCount, style: widget.style),
        ),
      ],
    );
  }
}
