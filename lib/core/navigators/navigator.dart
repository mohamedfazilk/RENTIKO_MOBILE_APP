import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppNavigator {
  // Navigate to a page by route name
  static Future open(String routeName, {dynamic arguments}) async {
    await Get.toNamed(
      routeName,
      arguments: arguments,
    );
  }

  // Replace current page with a new one
  static Future<void> openClosingCurrent(String routeName,
      {dynamic arguments}) async {
    await Get.offNamed(
      routeName,
      arguments: arguments,
    );
  }

  // Clear stack and open a new page
  static Future<void> openAsNewPage(String routeName,
      {dynamic arguments}) async {
    await Get.offAllNamed(routeName, arguments: arguments);
  }

  // Close current screen or dialog
  static void close({dynamic result}) {
    Get.back(result: result, closeOverlays: true);
  }

  // Close dialog with optional result
  static void closeDialog({dynamic result}) {
    Get.back(result: result);
  }
}

class Screen {
  // Default navigation without animation
  static Future? open(Widget page) => Get.to(page);

  // Navigation with bottom-to-top slide animation
  static Future? openWithSlideUp(Widget page) => Get.to(
        page,
        transition: Transition.downToUp,
        duration: Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );

  // Custom bottom-to-top animation with more control
  static Future? openWithCustomSlideUp(Widget page) => Get.to(
        page,
        routeName: page.runtimeType.toString(),
        transition: Transition.downToUp,
        duration: Duration(milliseconds: 400),
        curve: Curves.fastOutSlowIn,
      );

  // Bottom-to-top with fade animation
  static Future? openWithSlideUpFade(Widget page) => Get.to(
        page,
        transition: Transition.downToUp,
        duration: Duration(milliseconds: 600),
        curve: Curves.easeOut,
        opaque: false, // Allows background to show through
      );

  static Future? openClosingCurrent(Widget page) => Get.off(page);

  static Future? openClosingCurrentWithSlideUp(Widget page) => Get.off(
        page,
        transition: Transition.downToUp,
        duration: Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );

  static Future? openAsNewPage(Widget page) => Get.offAll(() => page);

  static Future? openAsNewPageWithSlideUp(Widget page) => Get.offAll(
        () => page,
        transition: Transition.downToUp,
        duration: Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );

  static close({Object? result}) => Get.back(result: result);
}
