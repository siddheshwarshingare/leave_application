import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SplashScreen extends StatefulWidget {
  final Widget nextScreen;

  const SplashScreen({super.key, required this.nextScreen});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _checkingUpdate = false;

  static const Color navy = Color(0xFF102A56);
  static const Color lightBlue = Color(0xFFEAF1FB);
  static const Color background = Color(0xFFF7F9FD);

  late AnimationController _animationController;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  late Animation<double> _textFadeAnimation;

  @override
  void initState() {
    super.initState();

    _initializeAnimations();
    _startSplash();
  }

  // ==========================================
  // ANIMATIONS
  // ==========================================

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
          ),
        );

    _textFadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.45, 1.0, curve: Curves.easeIn),
    );

    _animationController.forward();
  }

  // ==========================================
  // SPLASH SCREEN
  // ==========================================

  Future<void> _startSplash() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final bool updateRequired = await _checkUpdateRequired();

    if (!mounted) return;

    if (updateRequired) {
      _showUpdateDialog();
      return;
    }

    _goToNextScreen();
  }

  // ==========================================
  // FIREBASE UPDATE CHECK
  // ==========================================

  Future<bool> _checkUpdateRequired() async {
    if (_checkingUpdate) return false;

    _checkingUpdate = true;

    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();

      final String currentVersion = packageInfo.version.trim();

      debugPrint('INSTALLED VERSION = $currentVersion');

      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('app_config')
              .doc('app_update')
              .get();

      if (!snapshot.exists) return false;

      final Map<String, dynamic>? data = snapshot.data();

      if (data == null) return false;

      final bool updateRequired = data['updateRequired'] == true;

      String latestVersion = data['latestVersion']?.toString().trim() ?? '';

      latestVersion = latestVersion.replaceAll('"', '');

      debugPrint('CURRENT VERSION = $currentVersion');
      debugPrint('LATEST VERSION = $latestVersion');

      if (!updateRequired) return false;

      if (latestVersion.isEmpty) return true;

      final int comparison = _compareVersions(currentVersion, latestVersion);

      return comparison < 0;
    } catch (e, stackTrace) {
      debugPrint('Error checking app update: $e');
      debugPrint('$stackTrace');

      return false;
    } finally {
      _checkingUpdate = false;
    }
  }

  int _compareVersions(String currentVersion, String latestVersion) {
    final List<int> current = _parseVersion(currentVersion);
    final List<int> latest = _parseVersion(latestVersion);

    final int maxLength = current.length > latest.length
        ? current.length
        : latest.length;

    for (int i = 0; i < maxLength; i++) {
      final int currentPart = i < current.length ? current[i] : 0;

      final int latestPart = i < latest.length ? latest[i] : 0;

      if (currentPart < latestPart) return -1;
      if (currentPart > latestPart) return 1;
    }

    return 0;
  }

  List<int> _parseVersion(String version) {
    return version
        .split('.')
        .map(
          (part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        )
        .toList();
  }

  // ==========================================
  // UPDATE DIALOG
  // ==========================================

  void _showUpdateDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),

            icon: Container(
              height: 55,
              width: 55,
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: navy,
                size: 28,
              ),
            ),

            title: const Text(
              'Update Available',
              style: TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),

            content: const Text(
              'A new version of the app is available. '
              'Please update the app to continue.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
                height: 1.5,
              ),
            ),

            actionsAlignment: MainAxisAlignment.center,

            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _openPlayStore,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Update Now',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPlayStore() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final packageName = packageInfo.packageName;

      final Uri playStoreUrl = Uri.https(
        'play.google.com',
        '/store/apps/details',
        {'id': packageName},
      );

      final bool launched = await launchUrl(
        playStoreUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('Unable to launch Play Store URL');
      }
    } catch (e) {
      debugPrint('Error opening Play Store: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open the update page. Please try again.'),
        ),
      );
    }
  }

  // ==========================================
  // NAVIGATION
  // ==========================================

  void _goToNextScreen() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => widget.nextScreen),
    );
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ==========================================
  // SPLASH UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return MaterialApp(
      home: Scaffold(
        backgroundColor: background,

        body: SafeArea(
          child: SizedBox.expand(
            child: Stack(
              children: [
                // Background decorative circles
                Positioned(
                  top: -100,
                  right: -90,
                  child: Container(
                    height: 240,
                    width: 240,
                    decoration: BoxDecoration(
                      color: lightBlue.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),

                Positioned(
                  bottom: -120,
                  left: -100,
                  child: Container(
                    height: 200,
                    width: 260,
                    decoration: BoxDecoration(
                      color: lightBlue.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),

                // Main content
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // ANIMATED LOGO
                        FadeTransition(
                          opacity: _fadeAnimation,

                          child: SlideTransition(
                            position: _slideAnimation,

                            child: ScaleTransition(
                              scale: _scaleAnimation,

                              child: Container(
                                width: screenWidth > 400
                                    ? 340
                                    : screenWidth - 48,

                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),

                                decoration: BoxDecoration(
                                  // color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),

                                  boxShadow: [
                                    // BoxShadow(
                                    //   color: navy.withValues(alpha: 0.08),
                                    //   blurRadius: 30,
                                    //   spreadRadius: 2,
                                    //   offset: const Offset(0, 12),
                                    // ),
                                  ],
                                ),

                                child: Image.asset(
                                  'assets/enquad_logo.png',
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 38),

                        // ANIMATED APP TITLE
                        FadeTransition(
                          opacity: _textFadeAnimation,

                          child: Column(
                            children: [
                              const Text(
                                'Leave Application',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: navy,
                                  letterSpacing: 0.3,
                                ),
                              ),

                              const SizedBox(height: 9),

                              const Text(
                                'Manage your leave with ease',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF718096),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 42),

                        // LOADING INDICATOR
                        FadeTransition(
                          opacity: _textFadeAnimation,

                          child: const SizedBox(
                            height: 27,
                            width: 27,

                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // BOTTOM BRANDING
                Positioned(
                  bottom: 18,
                  left: 0,
                  right: 0,

                  child: FadeTransition(
                    opacity: _textFadeAnimation,

                    child: const Text(
                      'POWERED BY Enquad Solutions (India) Pvt. Ltd.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF94A3B8),
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
