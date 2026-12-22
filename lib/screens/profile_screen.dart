import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:leave_application/screens/coff_history_screen.dart';
import 'package:leave_application/screens/dashboard_screen.dart';
import 'package:leave_application/screens/leave_history_screen.dart';
import 'package:leave_application/screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // ============================================================
  // FIREBASE
  // ============================================================

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Stream<DocumentSnapshot<Map<String, dynamic>>> get userStream {
    final uid = currentUser?.uid;

    if (uid == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> _logout(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _onTabTapped(BuildContext context, int targetIndex, int currentIndex) {
    if (targetIndex == currentIndex) return;

    Widget targetScreen;
    switch (targetIndex) {
      case 0:
        targetScreen = const DashboardScreen();
        break;
      case 1:
        targetScreen = const LeaveHistoryScreen();
        break;
      case 2:
        targetScreen = const CoffHistoryScreen();
        break;
      case 3:
        targetScreen = const ProfileScreen();
        break;
      default:
        return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 150),
        reverseTransitionDuration: const Duration(milliseconds: 150),
      ),
    );
  }

  Widget _bottomNavigationBar(BuildContext context, int currentIndex) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF102A56), Color(0xFF173867)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              _bottomNavItem(
                context,
                icon: Icons.home_rounded,
                label: "Home",
                selected: currentIndex == 0,
                onTap: () => _onTabTapped(context, 0, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.description_outlined,
                label: "My Leave",
                selected: currentIndex == 1,
                onTap: () => _onTabTapped(context, 1, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.history_rounded,
                label: "C-Off",
                selected: currentIndex == 2,
                onTap: () => _onTabTapped(context, 2, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.person_outline_rounded,
                label: "Profile",
                selected: currentIndex == 3,
                onTap: () => _onTabTapped(context, 3, currentIndex),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNavItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    final color = selected ? const Color(0xFFFF6B1A) : const Color(0xFF687284);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 2,
              width: selected ? 35 : 0,
              decoration: BoxDecoration(
                color: const Color(0xFFFF6B1A),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  static const Color _orange = Color(0xFFFF6B1A);
  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(
          child: Text(
            'User not logged in',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: _bottomNavigationBar(context, 3),

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF102A56), Color(0xFF173867)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),

        title: const Text(
          "My Profile",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),

      // ========================================================
      // BODY
      // ========================================================
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userStream,

        builder: (context, snapshot) {
          // ----------------------------------------------------
          // LOADING
          // ----------------------------------------------------

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF2563EB),
                ),
              ),
            );
          }

          // ----------------------------------------------------
          // ERROR
          // ----------------------------------------------------

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Something went wrong',
                style: TextStyle(fontSize: 13, color: Colors.red.shade400),
              ),
            );
          }

          // ----------------------------------------------------
          // NO DATA
          // ----------------------------------------------------

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Profile data not found',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            );
          }

          // ====================================================
          // FIREBASE DATA
          // ====================================================

          final data = snapshot.data!.data() ?? {};

          final String name = data['name']?.toString().trim().isNotEmpty == true
              ? data['name'].toString().trim()
              : 'Employee';

          final String role = data['role']?.toString().trim().isNotEmpty == true
              ? data['role'].toString().trim()
              : 'Employee';

          final String department =
              data['department']?.toString().trim().isNotEmpty == true
              ? data['department'].toString().trim()
              : '-';

          final String email =
              data['email']?.toString().trim().isNotEmpty == true
              ? data['email'].toString().trim()
              : currentUser!.email ?? '-';

          final String phone =
              data['phone']?.toString().trim().isNotEmpty == true
              ? data['phone'].toString().trim()
              : '-';
          final String empCode =
              data['emp_code']?.toString().trim().isNotEmpty == true
              ? data['emp_code'].toString().trim()
              : '-';
          final String employeeId =
              data['employeeId']?.toString().trim().isNotEmpty == true
              ? data['employeeId'].toString().trim()
              : '-';

          final String manager =
              data['manager']?.toString().trim().isNotEmpty == true
              ? data['manager'].toString().trim()
              : '-';

          final String? profileImage =
              data['profileImage']?.toString().trim().isNotEmpty == true
              ? data['profileImage'].toString().trim()
              : null;

          // ====================================================
          // UI
          // ====================================================

          return SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),

              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),

              child: Column(
                children: [
                  // ==================================================
                  // MODERN PROFILE HEADER
                  // ==================================================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF102A56), Color(0xFF173867)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B4DE8).withOpacity(.18),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          right: 0,
                          top: -20,
                          child: Container(
                            height: 80,
                            width: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _orange.withOpacity(.55),
                                width: 1,
                              ),
                            ),
                          ),
                        ),

                        Positioned(
                          right: 70,
                          bottom: -35,
                          child: Container(
                            height: 80,
                            width: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _orange.withOpacity(.45),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            _ProfileAvatar(imageUrl: profileImage, name: name),

                            const SizedBox(height: 12),

                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Text(
                              role,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),

                            const SizedBox(height: 12),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ==================================================
                  // PERSONAL INFORMATION
                  // ==================================================
                  _ModernSection(
                    title: 'Personal Information',

                    children: [
                      _ModernProfileRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: email,
                      ),

                      const _ModernDivider(),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ==================================================
                  // WORK INFORMATION
                  // ==================================================
                  _ModernSection(
                    title: 'Work Information',

                    children: [
                      const _ModernDivider(),

                      _ModernProfileRow(
                        icon: Icons.business_outlined,
                        label: 'Department',
                        value: department,
                      ),

                      const _ModernDivider(),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ==================================================
                  // LOGOUT BUTTON
                  // ==================================================
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => _showLogoutDialog(context),
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: Color(0xFFDC2626),
                      ),
                      label: const Text(
                        "Logout",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFF1F2),
                        foregroundColor: const Color(0xFFDC2626),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ==================================================
                  // FOOTER
                  // ==================================================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,

                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 13,
                        color: Color(0xFF94A3B8),
                      ),

                      const SizedBox(width: 5),

                      Text(
                        'Your information is securely stored',

                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // LOGOUT DIALOG
  // ============================================================

  // ============================================================
  // LOGOUT BOTTOM SHEET
  // ============================================================

  void _showLogoutDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (dialogContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF102A56), Color(0xFF173867)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                "Logout?",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Are you sure you want to logout from your account?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(dialogContext);
                          await _logout(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFAD42),
                          foregroundColor: const Color(0xFF102A56),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          "Logout",
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ==================================================================
// MODERN SECTION
// ==================================================================

class _ModernSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _ModernSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(14),

        border: Border.all(color: const Color(0xFFE8EDF3)),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 5),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 5),

              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),

            ...children,
          ],
        ),
      ),
    );
  }
}

// ==================================================================
// MODERN PROFILE ROW
// ==================================================================

class _ModernProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ModernProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),

      child: Row(
        children: [
          // ICON
          Container(
            width: 30,
            height: 30,

            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),

            child: Icon(icon, size: 15, color: const Color(0xFF64748B)),
          ),

          const SizedBox(width: 10),

          // LABEL
          SizedBox(
            width: 78,

            child: Text(
              label,

              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // VALUE
          Expanded(
            child: Text(
              value,

              maxLines: 2,

              overflow: TextOverflow.ellipsis,

              textAlign: TextAlign.right,

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================================
// DIVIDER
// ==================================================================

class _ModernDivider extends StatelessWidget {
  const _ModernDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9));
  }
}

// ==================================================================
// PROFILE AVATAR
// ==================================================================

class _ProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;

  const _ProfileAvatar({required this.imageUrl, required this.name});

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return 'U';
    }

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,

      padding: const EdgeInsets.all(2),

      decoration: BoxDecoration(
        shape: BoxShape.circle,

        color: Colors.white,

        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),

      child: ClipOval(
        child: imageUrl != null
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,

                errorBuilder: (context, error, stackTrace) {
                  return _InitialsAvatar(initials: initials);
                },

                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  );
                },
              )
            : _InitialsAvatar(initials: initials),
      ),
    );
  }
}

// ==================================================================
// INITIALS AVATAR
// ==================================================================

class _InitialsAvatar extends StatelessWidget {
  final String initials;

  const _InitialsAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    const Color _orange = Color(0xFFFF6B1A);
    return Container(
      alignment: Alignment.center,

      decoration: const BoxDecoration(color: _orange),

      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
