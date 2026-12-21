import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:intl/intl.dart';
import 'package:leave_application/constants/app_colors.dart';
import 'package:leave_application/screens/apply_c_off_screen.dart';

import 'package:leave_application/screens/apply_wfh_screen.dart';
import 'package:leave_application/screens/coff_history_screen.dart';
import 'package:leave_application/screens/leave_history_screen.dart';
import 'package:leave_application/screens/leave_screen.dart';
import 'package:leave_application/screens/notification.dart';
import 'package:leave_application/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../machine_api/controller/get_all_employee_controller.dart';
import '../machine_api/screen/admin/admin_attendance_screen.dart';
import '../machine_api/screen/attendance/employee_attedance_screen.dart';
import 'holiday_list_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final EmployeeController employeeController = Get.put(
    EmployeeController(
      apiKey: "token 195b2bad9730c7b02b29b079a247fa5dd9974201",
    ),
  );

  String name = "";
  String role = "";
  String email = "";
  double totalLeave = 0;
  double usedLeave = 0;
  double clLeave = 3;
  double slLeave = 10;
  double coffCl = 0;
  double remainingLeave = 0;

  @override
  void initState() {
    super.initState();
    getHolidays();
    getUserData();
    getLeaveData();
    //  markAllRead();
  }

  Future<void> getHolidays() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('holidays')
          .get();

      for (final doc in snapshot.docs) {
        print('ID: ${doc.id}');
        print('DATA: ${doc.data()}');
      }
    } catch (e) {
      print('HOLIDAY FETCH FAILED: $e');
    }
  }

  Future<void> showPunchDetails(
    BuildContext context,
    String attendanceId,
  ) async {
    QuerySnapshot snap = await FirebaseFirestore.instance
        .collection('attendance')
        .doc(attendanceId)
        .collection('punches')
        .orderBy('time')
        .get();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Attendance Details"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: snap.docs.length,
              itemBuilder: (_, index) {
                var punch = snap.docs[index];

                DateTime time = (punch['time'] as Timestamp).toDate();

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: punch['type'] == "IN"
                        ? Colors.green
                        : Colors.red,
                    child: Icon(
                      punch['type'] == "IN" ? Icons.login : Icons.logout,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(punch['type'] == "IN" ? "Punch In" : "Punch Out"),
                  subtitle: Text(time.toString()),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> getLeaveData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final String uid = user.uid;

      // ============================================================
      // 1. GET CURRENT LEAVE BALANCE FROM FIRESTORE
      // ============================================================

      final DocumentSnapshot leaveDoc = await FirebaseFirestore.instance
          .collection('toatl_leave')
          .doc(uid)
          .get();

      if (!leaveDoc.exists) {
        print("Leave document not found");
        return;
      }

      final data = leaveDoc.data() as Map<String, dynamic>;

      // Firestore stores these as Strings:
      // Cl = "1"
      // Sl = "6.5"

      final double cl = double.tryParse(data['Cl']?.toString() ?? '0') ?? 0.0;

      final double sl = double.tryParse(data['Sl']?.toString() ?? '0') ?? 0.0;
      final double coff =
          double.tryParse(data['coffCl']?.toString() ?? '0') ?? 0.0;

      // Current remaining balance
      final double total = cl + sl + coff;

      // ============================================================
      // 2. GET APPROVED LEAVES
      // ============================================================

      final QuerySnapshot snap = await FirebaseFirestore.instance
          .collection('leave_requests')
          .where('uid', isEqualTo: uid)
          .where('status', isEqualTo: 'Approved')
          .get();

      double used = 0.0;

      for (final doc in snap.docs) {
        final value = doc['days'];

        if (value is num) {
          used += value.toDouble();
        } else {
          used += double.tryParse(value.toString()) ?? 0.0;
        }
      }

      // ============================================================
      // 3. UPDATE UI
      // ============================================================

      if (!mounted) return;

      setState(() {
        clLeave = cl;
        slLeave = sl;
        coffCl = coff;
        totalLeave = total;

        usedLeave = used;

        // IMPORTANT:
        // If Cl + Sl represents CURRENT remaining balance,
        // don't subtract used again.
        remainingLeave = total;
      });

      print("CL = $cl");
      print("SL = $sl");
      print("coffCl = $coffCl");
      print("Current Balance = $total");
      print("Approved Used = $used");
      print("Remaining = $total");
    } catch (e) {
      print("ERROR: $e");
    }
  }

  Widget actionCard({
    required IconData icon,
    required String title,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 115,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),

              const Spacer(),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> markAllRead() async {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    QuerySnapshot snap = await FirebaseFirestore.instance
        .collection('notifications')
        .where('uid', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in snap.docs) {
      await doc.reference.update({"isRead": true});
    }
  }

  getUserData() async {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    DocumentSnapshot user = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    setState(() {
      name = user['name'];
      role = user['role'];
      email = user['email'];
    });
  }

  logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.clear();

    await FirebaseAuth.instance.signOut();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Widget quickActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: colors.first.withOpacity(0.18),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Container(
            height: MediaQuery.sizeOf(context).height / 2,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: const Color(0xff374151), size: 23),
                ),

                const Spacer(),

                // Title
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xff1F2937),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 3),

                // Subtitle
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xff4B5563),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const Spacer(),

                // Arrow
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    height: 30,
                    width: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xff374151),
                      size: 17,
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

  Widget leaveCard({
    required String title,
    required String value,
    required Color startColor,
    required Color endColor,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        height: 110,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [startColor, endColor],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: startColor.withOpacity(0.20),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xff374151), size: 18),
            ),

            const Spacer(),

            // Value
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                color: Color(0xff1F2937),
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 2),

            // Title
            Text(
              title,
              style: const TextStyle(
                color: Color(0xff4B5563),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // ENQUAD LOGO
  // ================================================================

  Widget _enquadLogo() {
    return const Text(
      "ENQUAD",
      style: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -.3,
      ),
    );
  }

  // ================================================================
  // PROFILE AVATAR
  // ================================================================

  Widget _profileAvatar({double size = 40}) {
    final initial = name.isNotEmpty ? name.trim()[0].toUpperCase() : "U";

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
      },
      child: Container(
        height: size,
        width: size,
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: CircleAvatar(
          backgroundColor: const Color(0xFFE9EEF7),
          child: Text(
            initial,
            style: TextStyle(
              color: AppColors.navy,
              fontSize: size * .40,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // WELCOME CARD
  // ================================================================

  Widget _welcomeCard() {
    return Container(
      width: double.infinity,
      height: MediaQuery.sizeOf(context).height / 7,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF102A56), Color(0xFF173867)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.12),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            right: 130,
            top: -25,
            child: Container(
              height: 60,
              width: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.orange.withOpacity(.55),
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
                  color: AppColors.orange.withOpacity(.45),
                  width: 1,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Welcome back, 👋",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        name.isEmpty ? "Employee" : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 7),

                      const Text(
                        "Have a great day at work!",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                // Large profile circle
                Container(
                  height: 85,
                  width: 85,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(.15),
                    border: Border.all(
                      color: Colors.white.withOpacity(.8),
                      width: 2,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.orange,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : "M",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION HEADER
  // ================================================================

  Widget _sectionHeader({
    required String title,
    required String subtitle,
    VoidCallback? onViewAll,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.dashboardTextDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .2,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.dashboardTextGrey,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        if (onViewAll != null)
          GestureDetector(
            onTap: onViewAll,
            child: const Row(
              children: [
                Text(
                  "View All",
                  style: TextStyle(
                    color: AppColors.orange,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.orange,
                  size: 15,
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ================================================================
  // LEAVE CARD
  // ================================================================

  Widget referenceLeaveCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        height: 102,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE9ECF2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.035),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(.12),
                border: Border.all(color: color.withOpacity(.25), width: 1),
              ),
              child: Icon(icon, color: color, size: 17),
            ),

            const SizedBox(height: 6),

            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.dashboardTextDark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),

            const Spacer(),

            Container(
              height: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // QUICK ACTION CARD
  // ================================================================

  Widget _referenceActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Ink(
            height: 67,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE9ECF2)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(.025),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(13),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: color.withOpacity(.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.dashboardTextDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.dashboardTextGrey,
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  margin: const EdgeInsets.only(right: 8),
                  height: 27,
                  width: 27,
                  decoration: BoxDecoration(
                    color: color.withOpacity(.09),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: color,
                    size: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // UPCOMING HOLIDAYS
  // ================================================================

  Widget _holidaysSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('holidays').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Text('No upcoming holidays');
        }

        final now = DateTime.now();

        final upcomingHolidays = snapshot.data!.docs.where((doc) {
          try {
            // Document ID example: 01-Jan-2026
            final date = DateFormat('dd-MMM-yyyy').parse(doc.id);

            return !date.isBefore(DateTime(now.year, now.month, now.day));
          } catch (e) {
            return false;
          }
        }).toList();

        // Sort nearest holiday first
        upcomingHolidays.sort((a, b) {
          final dateA = DateFormat('dd-MMM-yyyy').parse(a.id);
          final dateB = DateFormat('dd-MMM-yyyy').parse(b.id);

          return dateA.compareTo(dateB);
        });

        if (upcomingHolidays.isEmpty) {
          return const Text('No upcoming holidays');
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE9ECF2)),
          ),
          child: Column(
            children: List.generate(upcomingHolidays.length, (index) {
              final doc = upcomingHolidays[index];

              final data = doc.data() as Map<String, dynamic>;

              final date = DateFormat('dd-MMM-yyyy').parse(doc.id);

              final day = DateFormat('dd').format(date);
              final month = DateFormat('MMM').format(date).toUpperCase();

              final holidayName =
                  data['holiday']?.toString() ??
                  data['holiday']?.toString() ??
                  'Holiday';

              final weekday = DateFormat('EEEE').format(date);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3EC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text(
                                day,
                                style: const TextStyle(
                                  color: AppColors.orange,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                month,
                                style: const TextStyle(
                                  color: AppColors.orange,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                holidayName,
                                style: const TextStyle(
                                  color: AppColors.dashboardTextDark,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                weekday,
                                style: const TextStyle(
                                  color: AppColors.dashboardTextGrey,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Icon(
                          Icons.calendar_month_outlined,
                          color: AppColors.orange,
                          size: 18,
                        ),
                      ],
                    ),
                  ),

                  if (index != upcomingHolidays.length - 1)
                    const Divider(
                      height: 1,
                      indent: 10,
                      endIndent: 10,
                      color: Color(0xFFF0F1F4),
                    ),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  // ================================================================
  // BOTTOM NAVIGATION
  // ================================================================

  void _onTabTapped(int targetIndex, int currentIndex) {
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

  Widget _bottomNavigationBar() {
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
                icon: Icons.home_rounded,
                label: "Home",
                selected: true,
                onTap: () => _onTabTapped(0, 0),
              ),

              _bottomNavItem(
                icon: Icons.description_outlined,
                label: "My Leave",
                onTap: () => _onTabTapped(1, 0),
              ),

              _bottomNavItem(
                icon: Icons.history_rounded,
                label: "C-Off",
                onTap: () => _onTabTapped(2, 0),
              ),

              // _bottomNavItem(
              //   icon: Icons.access_time_outlined,
              //   label: "Attendance",
              //   onTap: () {
              //     ScaffoldMessenger.of(context).showSnackBar(
              //       SnackBar(
              //         content: Text("Attendance feature is under development."),
              //       ),
              //     );
              //   },
              // ),
              _bottomNavItem(
                icon: Icons.person_outline_rounded,
                label: "Profile",
                onTap: () => _onTabTapped(3, 0),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNavItem({
    required IconData icon,
    required String label,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    final color = selected ? AppColors.orange : const Color(0xFF687284);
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
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _onWillPop(BuildContext context) async {
    final shouldExit = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (dialogContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.exit_to_app_rounded,
                  color: Color(0xFFDC2626),
                  size: 27,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                "Exit App?",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF172033),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Are you sure you want to close the application?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFF6B7280),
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
                          Navigator.pop(dialogContext, false);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF374151),
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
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
                        onPressed: () {
                          Navigator.pop(dialogContext, true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          "Exit",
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

    return shouldExit == true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await _onWillPop(context);
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.dashboardBackground,

        // ============================================================
        // TOP BAR
        // ============================================================
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,

          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF102A56), Color(0xFF173867)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          title: _enquadLogo(),

          centerTitle: true,

          actions: [
            // Notification
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationScreen(),
                      ),
                    );

                    if (mounted) {
                      setState(() {});
                    }
                  },
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .where(
                        'uid',
                        isEqualTo: FirebaseAuth.instance.currentUser!.uid,
                      )
                      .where('isRead', isEqualTo: false)
                      .snapshots(),

                  builder: (context, snapshot) {
                    final count = snapshot.data?.docs.length ?? 0;

                    if (count == 0) {
                      return const SizedBox();
                    }

                    return Positioned(
                      right: 5,
                      top: 3,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 17,
                          minHeight: 17,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            count > 99 ? "99+" : "$count",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(width: 12),
          ],
        ),

        // ============================================================
        // BOTTOM NAVIGATION
        // ============================================================
        bottomNavigationBar: _bottomNavigationBar(),

        // ============================================================
        // BODY
        // ============================================================
        body: SafeArea(
          child: RefreshIndicator(
            color: AppColors.orange,

            onRefresh: () async {
              await getUserData();
              await getLeaveData();
            },

            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==================================================
                  // WELCOME
                  // ==================================================
                  _welcomeCard(),

                  const SizedBox(height: 23),

                  // ==================================================
                  // LEAVE BALANCE
                  // ==================================================
                  _sectionHeader(
                    title: "Leave Balance",
                    subtitle: "Your current leave overview",
                    onViewAll: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LeaveHistoryScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 13),

                  Row(
                    children: [
                      referenceLeaveCard(
                        title: "CL Leave",
                        value: clLeave.toString(),
                        color: AppColors.green,
                        icon: Icons.event_available_rounded,
                      ),

                      const SizedBox(width: 5),

                      referenceLeaveCard(
                        title: "SL Leave",
                        value: slLeave.toString(),
                        color: AppColors.blue,
                        icon: Icons.medical_services_rounded,
                      ),
                      const SizedBox(width: 5),
                      if (double.tryParse(coffCl.toString()) != null &&
                          double.parse(coffCl.toString()) > 0)
                        referenceLeaveCard(
                          title: "C-Off",
                          value: coffCl.toString(),
                          color: AppColors.orange.withValues(alpha: 0.7),
                          icon: Icons.event_repeat_rounded,
                        ),
                      const SizedBox(width: 5),

                      referenceLeaveCard(
                        title: "Remaining",
                        value: remainingLeave.toString(),
                        color: AppColors.purple,
                        icon: Icons.stars_rounded,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // QUICK ACTIONS
                  // ==================================================
                  _sectionHeader(
                    title: "Quick Actions",
                    subtitle: "Manage your attendance and leaves",
                  ),

                  const SizedBox(height: 13),

                  Row(
                    children: [
                      _referenceActionCard(
                        title: "Apply Leave",
                        subtitle: "Submit a new request",
                        icon: Icons.edit_calendar_rounded,
                        color: AppColors.green,

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ApplyLeaveScreen(),
                            ),
                          );
                        },
                      ),

                      const SizedBox(width: 10),

                      _referenceActionCard(
                        title: "C-Off",
                        subtitle: "Submit a new request Track leave status",
                        icon: Icons.description_rounded,
                        color: AppColors.blue,

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ApplyCOffScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      _referenceActionCard(
                        title: "WFH",
                        subtitle: "Apply WFH leave status",
                        icon: Icons.description_rounded,
                        color: AppColors.blue,

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ApplyWFHScreen(),
                            ),
                          );
                        },
                      ),

                      const SizedBox(width: 10),

                      _referenceActionCard(
                        title: "My Attendance",
                        subtitle: "View attendance history",
                        icon: Icons.history_rounded,
                        color: AppColors.orange,

                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      "Attendance history is coming soon.",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.all(16),
                              duration: const Duration(seconds: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ==================================================
                  // UPCOMING HOLIDAYS
                  // ==================================================
                  _sectionHeader(
                    title: "Upcoming Holidays",
                    subtitle: "",
                    onViewAll: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HolidayListScreen(),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  _holidaysSection(),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
