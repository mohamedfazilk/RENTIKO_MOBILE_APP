import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';

Widget Function(BuildContext, Widget?)? appBuilder = (context, child) {
  if (child == null) return const SizedBox.shrink();
  // FToastBuilder adds the Overlay that showToast needs; without it every
  // toast fails with "Overlay is null".
  return FToastBuilder()(
    context,
    AccessibilityConfigWidget(
      child: ScrollConfiguration(
        behavior: ScrollBehaviorModified(),
        child: child,
      ),
    ),
  );
};

class ScrollBehaviorModified extends ScrollBehavior {
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

class AccessibilityConfigWidget extends StatelessWidget {
  final Widget child;

  const AccessibilityConfigWidget({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        boldText: false,
        textScaler: const TextScaler.linear(1.0),
      ),
      child: child,
    );
  }
}
