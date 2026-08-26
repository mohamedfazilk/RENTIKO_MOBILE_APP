import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/config/app_config.dart';
import 'core/config/config.dart';
import 'core/config/scroll_behaviour.dart';
import 'core/extensions/context_ext.dart';
import 'core/theme/app_theme.dart';

void mainCommon() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    return ScreenUtilInit(
      designSize: context.isFoldable
          ? const Size(800, 800) // Larger width for foldables/tablets
          : const Size(393, 852),
      minTextAdapt: true,
      splitScreenMode: true,
      child: GetMaterialApp(
        navigatorKey: navigatorKey,
        title: AppConfig.instance.appName,
        theme: appTheme,
        themeMode: ThemeMode.light,
        initialBinding: BindingsBuilder(() {}),
        debugShowCheckedModeBanner: false,
        builder: appBuilder,
        initialRoute: AppRoutes.splash,
        getPages: AppPages.pages,
      ),
    );
  }
}
