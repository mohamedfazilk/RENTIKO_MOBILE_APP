import 'dart:ui';

import 'package:flutter/material.dart';

extension ContextExtension on BuildContext {
  bool get isPortrait =>
      MediaQuery.of(this).orientation == Orientation.portrait;

  MediaQueryData get device => MediaQuery.of(this);

  Size get deviceSize => MediaQuery.of(this).size;

  // Foldable device detection
  List<DisplayFeature> get displayFeatures =>
      MediaQuery.of(this).displayFeatures;

  bool get hasHinge => displayFeatures.any((feature) =>
      feature.type == DisplayFeatureType.hinge ||
      feature.type == DisplayFeatureType.fold);

  bool get isFoldable => hasHinge || deviceSize.width > 700;
}
