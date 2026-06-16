import 'package:flutter/services.dart';

vibrateFn() async {
  await HapticFeedback.lightImpact();
}
