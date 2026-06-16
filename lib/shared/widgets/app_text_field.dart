import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';

import '../../core/theme/colors.dart';
import '../utils/constants.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.hint,
    this.maxLines,
    this.controller,
    this.isOutlineBorder = true,
    this.labelText,
    this.prefixIcon,
    this.hintColor,
    this.bgColor,
    this.borderClr,
    this.style,
    this.textFieldHeight,
    this.borderRadius,
    this.suffixText,
    this.suffixIcon,
    this.suffixStyle,
    this.hintStyle,
    this.onChanged,
    this.readOnly = false,
    this.autofocus = false,
    this.onTap,
    this.keyboardType,
    this.textAlign,
    this.textInputAction,
    this.onEditingComplete,
    this.inputFormatters,
    this.autofillHints,
    this.contentPadding,
    this.focusNode,
    this.obscureText = false,
    this.validator,
  });

  final String? hint, labelText, suffixText;
  final TextEditingController? controller;
  final bool isOutlineBorder;
  final int? maxLines;
  final bool? obscureText;
  final Color? bgColor, borderClr, hintColor;
  final Widget? prefixIcon, suffixIcon;
  final TextStyle? style, suffixStyle, hintStyle;
  final double? borderRadius, textFieldHeight;

  final void Function(String)? onChanged;
  final void Function()? onTap;
  final TextInputType? keyboardType;

  final bool readOnly;

  final TextAlign? textAlign;
  final TextInputAction? textInputAction;
  final Function()? onEditingComplete;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool? autofocus;
  final String? Function(String?)? validator;
  final Iterable<String>? autofillHints;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    return onTap != null
        ? InkWell(
            onTap: onTap,
            child: IgnorePointer(ignoring: true, child: buildBtn(context)),
          )
        : buildBtn(context);
  }

  Container buildBtn(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: inputFiledVMargin),
      child: TextFormField(
        // autocorrect: false,
        obscureText: obscureText ?? false,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        validator: validator,

        //  textInputAction: TextInputAction.done,
        autofillHints: autofillHints,
        focusNode: focusNode,
        inputFormatters: inputFormatters,
        autofocus: autofocus ?? false,
        onEditingComplete: onEditingComplete,
        controller: controller,
        textInputAction: textInputAction ?? TextInputAction.next,
        // cursorColor: Colors.black,
        maxLines: (obscureText ?? false) ? 1 : maxLines,
        textDirection: Localizations.localeOf(context).languageCode == 'ar'
            ? TextDirection.rtl
            : TextDirection.ltr,
        style:
            style ??
            TextStyle(
              fontFamily: context.fontSemiBold,
              color: Colors.black,
              fontSize: 14.sp,
              letterSpacing: 0.sp,
            ),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        onChanged: onChanged,
        enabled: true,
        keyboardType: keyboardType,
        readOnly: onTap != null ? true : readOnly,
        textAlign: textAlign ?? TextAlign.start,
        decoration: InputDecoration(
          hintTextDirection:
              Localizations.localeOf(context).languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          errorMaxLines: 2,
          errorStyle: TextStyle(
            color: Colors.red,
            fontSize: 12.sp,
            fontFamily: context.fontRegular,
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius ?? 9.r),
            borderSide: BorderSide(color: Colors.red),
          ),
          fillColor: bgColor,
          filled: bgColor == null ? false : true,
          hintText: hint,
          suffixText: suffixText,
          suffixStyle: suffixStyle,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          labelText: labelText,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          // labelStyle: TextStyle(
          //     color: HexColor("#B4B4B4"),
          //     fontFamily: manrope400,
          //     fontSize: 13.sp),
          hintStyle:
              hintStyle ??
              TextStyle(
                fontFamily: context.fontRegular,
                fontSize: 14.sp,
                letterSpacing: 0.sp,
                color: hintColor ?? textDisabledClr,
              ),
          border: _setBorder(),
          enabledBorder: _setBorder(
            borderClr: borderClr,
            borderRadius: borderRadius,
          ),
          focusedBorder: _setBorder(
            borderClr: borderClr ?? textDisabledClr,
            borderRadius: borderRadius,
          ),
          disabledBorder: _setBorder(),
          contentPadding:
              contentPadding ??
              EdgeInsets.symmetric(
                horizontal: isOutlineBorder ? 20.w : 4.w,
                vertical: textFieldHeight?.h ?? 20.h,
              ),
        ),
      ),
    );
  }

  InputBorder _setBorder({Color? borderClr, double? borderRadius}) {
    return isOutlineBorder
        ? OutlineInputBorder(
            borderSide: BorderSide(color: borderClr ?? textDisabledClr),
            borderRadius: BorderRadius.circular(borderRadius ?? 9),
          )
        : UnderlineInputBorder(
            borderSide: BorderSide(color: borderClr ?? textDisabledClr),
          );
  }
}
