// import 'dart:io';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';

// import 'dart:ui';

// import '../config/config.dart';

// class DeveloperModeChecker {
//   static const _channel = MethodChannel(
//     'com.zopshoCourier.app.dev_mode_checker',
//   );

//   static Future<bool> check(BuildContext context) async {
//     if (!Platform.isAndroid) return false;

//     try {
//       final bool isDevMode = await _channel.invokeMethod('isDevModeEnabled');

//       if (isDevMode) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           final BuildContext? context = navigatorKey.currentState?.context;
//           if (context != null) {
//             showAdaptiveDialog(
//               context: context,
//               barrierDismissible: false,
//               builder: (_) => const DevMdoeWarning(),
//             );
//           }
//         });
//       }

//       return isDevMode;
//     } on PlatformException catch (e) {
//       debugPrint('Developer mode check failed: $e');
//       return false;
//     }
//   }
// }

// class DevMdoeWarning extends StatelessWidget {
//   const DevMdoeWarning({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Stack(
//         children: [
//           WillPopScope(
//             onWillPop: () async => false,
//             child: BackdropFilter(
//               filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
//               child: Container(
//                 color: Colors.black.withOpacity(0.6),
//                 child: Center(
//                   child: Container(
//                     margin: const EdgeInsets.all(20),
//                     decoration: BoxDecoration(
//                       color: Colors.white,
//                       borderRadius: BorderRadius.circular(15),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withOpacity(0.3),
//                           blurRadius: 15,
//                           offset: const Offset(0, 5),
//                         ),
//                       ],
//                     ),
//                     child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Container(
//                           padding: const EdgeInsets.all(20),
//                           decoration: const BoxDecoration(
//                             color: Colors.red,
//                             borderRadius: BorderRadius.only(
//                               topLeft: Radius.circular(15),
//                               topRight: Radius.circular(15),
//                             ),
//                           ),
//                           child: const Row(
//                             children: [
//                               Icon(
//                                 Icons.warning_amber_rounded,
//                                 color: Colors.white,
//                                 size: 30,
//                               ),
//                               SizedBox(width: 10),
//                               Expanded(
//                                 child: Text(
//                                   'Developer Mode Warning',
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 20,
//                                     fontWeight: FontWeight.bold,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         Padding(
//                           padding: const EdgeInsets.all(20),
//                           child: Column(
//                             children: [
//                               const Text(
//                                 'Developer Mode is currently enabled on this device.',
//                                 style: TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.w500,
//                                   color: Colors.black87,
//                                 ),
//                                 textAlign: TextAlign.center,
//                               ),
//                               const SizedBox(height: 15),
//                               const Text(
//                                 'Please disable Developer Mode before using this application.',
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   color: Colors.black54,
//                                 ),
//                                 textAlign: TextAlign.center,
//                               ),
//                               const SizedBox(height: 30),
//                               ElevatedButton(
//                                 onPressed: () {
//                                   SystemNavigator.pop();
//                                 },
//                                 style: ElevatedButton.styleFrom(
//                                   backgroundColor: Colors.red,
//                                   padding: const EdgeInsets.symmetric(
//                                     horizontal: 40,
//                                     vertical: 15,
//                                   ),
//                                   shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(10),
//                                   ),
//                                 ),
//                                 child: Text(
//                                   'Exit App',
//                                   style: TextStyle(
//                                     fontSize: 18.sp,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.white,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
