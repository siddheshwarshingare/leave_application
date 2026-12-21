import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leave_application/constants/app_colors.dart';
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
  final Widget? screen;

  const MyApp({super.key, this.screen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        fontFamily: 'poppins',
        scaffoldBackgroundColor: AppColors.scaffoldBackground,
        primaryColor: AppColors.cardBlue,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.cardBlue),
        cardColor: AppColors.listItemCard,
      ),
      debugShowCheckedModeBanner: false,
      home: SplashScreen(nextScreen: screen ?? const LoginScreen()),
    );
  }
}
