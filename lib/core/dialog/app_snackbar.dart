import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:rentiko/core/extensions/localization_extension.dart';

import '../../shared/utils/fan.dart';
import '../../shared/widgets/app_text.dart';

bool isProcessing = false;
showToast(String message, {bool isError = true}) async {
  if (isProcessing) return;
  isProcessing = true;
  try {
    // Use GetX's overlay context
    BuildContext? context = Get.overlayContext;

    if (context == null) {
      // Fallback to print if context is not available
      if (kDebugMode) {
        print("Toast: $message");
      }
      isProcessing = false;
      return;
    }

    FToast flutterToast = FToast();
    flutterToast.init(context);
    flutterToast.removeQueuedCustomToasts();

    Widget toast = Container(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: isError ? Colors.black : Colors.green,
      ),
      child: AppText(
        message,
        family: context.fontSemiBold,
        align: TextAlign.center,
        color: Colors.white,
      ),
    );
    vibrateFn();
    flutterToast.showToast(
      child: toast,
      gravity: ToastGravity.TOP,
      toastDuration: const Duration(seconds: 3),
    );
    // Wait for the toast duration to prevent immediate re-triggering
    await Future.delayed(const Duration(seconds: 3));
  } catch (e) {
    if (kDebugMode) print("Error showing toast: $e");
  } finally {
    isProcessing = false;
  }
}
