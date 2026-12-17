// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:leave_application/machine_api/screen/admin/admin_leave_screen_pend_request.dart';
// import 'package:leave_application/screens/dashboard_screen.dart';
// import 'package:leave_application/screens/login_screen.dart';
// import 'package:leave_application/screens/splash_screen.dart';
// import 'package:leave_application/services/notification_service.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'firebase_options.dart';
// import 'machine_api/screen/admin/admin_leave_screen.dart';

// Future<Widget> checkLogin() async {
//   try {
//     SharedPreferences prefs = await SharedPreferences.getInstance();

//     bool isLoggedIn = prefs.getBool("isLoggedIn") ?? false;

//     if (isLoggedIn) {
//       User? user = FirebaseAuth.instance.currentUser;

//       if (user != null) {
//         DocumentSnapshot userDoc = await FirebaseFirestore.instance
//             .collection('users')
//             .doc(user.uid)
//             .get();

//         String role = userDoc['role'].toString().toLowerCase();

//         if (role == "admin") {
//           return const AdminLeaveRequestScreen();
//         }

//         return const DashboardScreen();
//       }
//     }
//   } catch (e) {
//     print("CHECK LOGIN ERROR = $e");
//   }

//   return const LoginScreen();
// }

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

//   await NotificationService.init();

//   Widget screen = await checkLogin();
//   await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
//   runApp(MyApp(screen: screen));
// }

// class MyApp extends StatelessWidget {
//   final Widget screen;

//   const MyApp({super.key, required this.screen});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       theme: ThemeData(
//         fontFamily: 'poppins',
//         scaffoldBackgroundColor: Color(0xFFF5F6FA),
//         primaryColor: Color(0xFF5B5FEF),
//         colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF5B5FEF)),
//         cardColor: Colors.white,
//       ),
//       debugShowCheckedModeBanner: false,
//       home: SplashScreen(nextScreen: screen),
//     );
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leave_application/machine_api/screen/admin/admin_leave_screen_pend_request.dart';
import 'package:leave_application/screens/dashboard_screen.dart';
import 'package:leave_application/screens/login_screen.dart';
import 'package:leave_application/screens/splash_screen.dart';
import 'package:leave_application/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'machine_api/screen/admin/admin_leave_screen.dart';

Future<Widget> checkLogin() async {
  try {
    final prefs = await SharedPreferences.getInstance();

    final isLoggedIn = prefs.getBool("isLoggedIn") ?? false;

    if (isLoggedIn) {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        final role = (userDoc.data()?['role'] ?? '').toString().toLowerCase();

        // Start the correct Firestore listener.
        if (role == 'admin') {
          await NotificationService.startListeningForAdmin();
          return const AdminLeaveRequestScreen();
        } else {
          await NotificationService.startListeningForUser(user.uid);
          return const DashboardScreen();
        }
      }
    }
  } catch (e) {
    debugPrint('CHECK LOGIN ERROR: $e');
  }

  return const LoginScreen();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Register the background FCM handler.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await NotificationService.init();

  final screen = await checkLogin();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(MyApp(screen: screen));
}

class MyApp extends StatelessWidget {
  final Widget screen;

  const MyApp({super.key, required this.screen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        fontFamily: 'poppins',
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        primaryColor: const Color(0xFF5B5FEF),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B5FEF)),
        cardColor: Colors.white,
      ),
      debugShowCheckedModeBanner: false,
      home: SplashScreen(nextScreen: screen),
    );
  }
}
