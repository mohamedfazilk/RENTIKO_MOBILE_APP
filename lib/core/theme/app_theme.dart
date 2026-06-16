import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

ThemeData appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: primarysClr,
    primary: primarysClr,
    surface: Colors.white,
    background: AppColors.surface,
  ),
  useMaterial3: true,
  appBarTheme: const AppBarTheme(
    color: Colors.white,
    scrolledUnderElevation: 0,
    centerTitle: true,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  ),
  splashColor: Colors.transparent,
  scaffoldBackgroundColor: AppColors.surface,
);

extension SystemUIHelper on Color {
  Brightness get iconBrightness {
    return computeLuminance() > 0.5 ? Brightness.dark : Brightness.light;
  }

  void setSystemUI() {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        statusBarBrightness: iconBrightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark, // iOS
        systemNavigationBarColor: this,
        systemNavigationBarIconBrightness: iconBrightness,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }
}

class DynamicScaffold extends StatelessWidget {
  final Widget? appBar;
  final Widget? body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final Color? backgroundColor;
  final bool automaticSystemUI;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  const DynamicScaffold({
    super.key,
    this.appBar,
    this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundColor,
    this.floatingActionButtonLocation,
    this.automaticSystemUI = true,
  });

  @override
  Widget build(BuildContext context) {
    final scaffoldColor =
        backgroundColor ?? Theme.of(context).scaffoldBackgroundColor;

    // Automatically set system UI if enabled
    if (automaticSystemUI) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scaffoldColor.setSystemUI();
      });
    }

    return Scaffold(
      appBar: appBar as PreferredSizeWidget?,
      body: body,
      backgroundColor: scaffoldColor,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}

void resetSystemUI() {
  if (Platform.isAndroid) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  } else {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  }
}
