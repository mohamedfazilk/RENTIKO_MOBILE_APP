import 'package:flutter/material.dart';
import '../../shared/utils/constants.dart';

class FontUtils {
  static String getFontWeight(BuildContext context, int weight) {
    switch (weight) {
      case 400:
        return urbanist400;
      case 500:
        return urbanist600;
      case 600:
        return urbanist600;
      case 700:
        return urbanist700;
      default:
        return urbanist400;
    }
  }
}

// 2. Update your LocalizationExtension to include font helper
extension LocalizationExtension on BuildContext {
  String fontWeight(int weight) => FontUtils.getFontWeight(this, weight);

  // Helper for common font weights
  String get fontRegular => fontWeight(400);
  String get fontMedium => fontWeight(500);
  String get fontSemiBold => fontWeight(600);
  String get fontBold => fontWeight(700);
}
