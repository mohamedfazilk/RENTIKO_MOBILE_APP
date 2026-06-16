import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';
import 'package:rentiko/core/theme/colors.dart';

class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.color,
    this.decorationColor,
    this.size = 14,
    this.align,
    this.maxLines,
    this.family,
    this.weight,
    this.style,
    this.height,
    this.letterSpacing = 0,
    this.onTap,
    this.overflow,
    this.fontStyle,
    this.isShowUnderline = false,
    this.istextDirectionEnglish = false,
  });

  const AppText.click(
    this.text, {
    super.key,
    this.color,
    this.decorationColor,
    this.size = 14,
    this.align,
    this.maxLines,
    this.family,
    this.weight,
    this.style,
    this.height,
    this.letterSpacing = 0,
    required this.onTap,
    this.overflow,
    this.fontStyle,
    this.isShowUnderline = false,
    this.istextDirectionEnglish = false,
  });

  final dynamic text;
  final String? family;
  final Color? color, decorationColor;
  final double? size;
  final TextAlign? align;
  final int? maxLines;
  final FontWeight? weight;
  final TextStyle? style;
  final double? height, letterSpacing;
  final void Function()? onTap;
  final TextOverflow? overflow;
  final bool isShowUnderline;
  final bool istextDirectionEnglish;
  final FontStyle? fontStyle;

  @override
  Widget build(BuildContext context) => onTap != null
      ? InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: buildText(context),
          ))
      : buildText(context);

  Text buildText(BuildContext context) {
    return Text('${text ?? ''}',
        maxLines: maxLines,
        overflow: overflow,
        softWrap: true,
        textScaler: MediaQuery.of(context).textScaler,
        textDirection: istextDirectionEnglish
            ? TextDirection.ltr
            : Localizations.localeOf(context).languageCode == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr,
        style: style ??
            TextStyle(
                fontSize: size?.sp,
                color: color ?? textPrimaryClr,
                fontWeight: weight,
                fontFamily: family ?? context.fontRegular,
                height: height?.h,
                fontStyle: fontStyle,
                letterSpacing: letterSpacing?.sp,
                decorationColor: decorationColor,
                decoration: isShowUnderline ? TextDecoration.underline : null),
        textAlign: align);
  }
}
