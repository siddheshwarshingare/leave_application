import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:leave_application/machine_api/screen/admin/add_holiday_dialog.dart';
import 'package:leave_application/machine_api/screen/admin/admin_leave_screen.dart';
import 'package:leave_application/machine_api/screen/admin/all_employee_leave_details_screen.dart';
import 'package:leave_application/machine_api/screen/admin/all_employee_leave_details_screen_excel.dart';
import 'package:leave_application/machine_api/screen/admin/assign_wfh_screen.dart';
import 'package:leave_application/screens/admin_attedance_screen.dart';

import 'package:leave_application/screens/hr_coff_screen.dart';
import 'package:leave_application/screens/leave_history_screen.dart';
import 'package:leave_application/screens/login_screen.dart';
import 'package:leave_application/screens/profile_screen.dart';
import 'package:leave_application/screens/signup_screen.dart';
import 'package:leave_application/screens/weekly_off_screen.dart';
import 'package:leave_application/screens/wfh_request_screen.dart';
import 'package:leave_application/services/email_service.dart';
import 'package:leave_application/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

import 'admin_attendance_screen.dart';
import 'admin_calendar_screen.dart';
import 'admin_notification_screen.dart';

class AdminLeaveRequestScreen extends StatefulWidget {
  const AdminLeaveRequestScreen({super.key});

  @override
  State<AdminLeaveRequestScreen> createState() => _AdminLeaveScreenState();
}

class _AdminLeaveScreenState extends State<AdminLeaveRequestScreen> {
  String? selectedUid;
  List users = [];
  int totalLeave = 13;
  double coffLeave = 0;
  double usedLeave = 0;
  double clLeave = 3;
  double slLeave = 10;
  double remainingLeave = 0;
  @override
  void initState() {
    super.initState();
    getUsers();
    //  getLeaveData();
    // markAllRead();
  }

  double _leaveNumber(dynamic value) {
    return double.tryParse(value?.toString() ?? '0') ?? 0.0;
  }

  String _formatBalance(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  Widget _buildEmailRow(String label, String email) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF8A8FA3),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              email.isEmpty ? 'Not available' : email,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF374151),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double leaveValue(dynamic value) {
    return double.tryParse(value?.toString() ?? '0') ?? 0.0;
  }

  String leaveString(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  // APPROVE: Deduct leave and update request together.
  Future<void> approveLeaveBalance({
    required String requestId,
    required String uid,
    required String leaveType,
    required double days,
  }) async {
    final db = FirebaseFirestore.instance;

    final requestRef = db.collection('leave_requests').doc(requestId);
    final balanceRef = db.collection('toatl_leave').doc(uid);

    await db.runTransaction((transaction) async {
      final requestSnapshot = await transaction.get(requestRef);
      final balanceSnapshot = await transaction.get(balanceRef);

      if (!requestSnapshot.exists || !balanceSnapshot.exists) {
        throw Exception('Leave request or employee balance not found');
      }

      final request = requestSnapshot.data()!;
      final balance = balanceSnapshot.data()!;

      // Only Pending requests can be approved.
      if (request['status'] != 'Pending') {
        throw Exception('This request is not Pending');
      }

      final cl = leaveValue(balance['Cl']);
      final sl = leaveValue(balance['Sl']);
      final coff = leaveValue(balance['coffCl']);

      final carryCl = leaveValue(balance['carryForwardCl']);
      final carrySl = leaveValue(balance['carryForwardSl']);

      final now = DateTime.now();

      final carryActive =
          now.year == 2027 &&
          !now.isBefore(DateTime(2027, 1, 1)) &&
          now.isBefore(DateTime(2027, 4, 1)) &&
          balance['carryForwardYear'] == 2026 &&
          balance['carryForwardExpired'] != true;

      double carryDeducted = 0;
      double currentDeducted = 0;

      final Map<String, dynamic> updates = {};

      if (leaveType == 'Casual Leave' || leaveType == 'Sick Leave') {
        final isCL = leaveType == 'Casual Leave';

        final current = isCL ? cl : sl;
        final carry = isCL ? carryCl : carrySl;

        final usableCarry = carryActive ? carry : 0.0;

        final available = current + usableCarry;

        if (days <= 0 || days > available) {
          throw Exception('Only ${leaveString(available)} days available');
        }

        carryDeducted = days < usableCarry ? days : usableCarry;

        currentDeducted = days - carryDeducted;

        if (isCL) {
          updates['Cl'] = leaveString(cl - currentDeducted);
          updates['carryForwardCl'] = leaveString(carryCl - carryDeducted);
        } else {
          updates['Sl'] = leaveString(sl - currentDeducted);
          updates['carryForwardSl'] = leaveString(carrySl - carryDeducted);
        }
      } else if (leaveType == 'C-OFF' || leaveType == 'COFF') {
        if (days <= 0 || days > coff) {
          throw Exception('Only ${leaveString(coff)} C-OFF available');
        }

        updates['coffCl'] = leaveString(coff - days);
      } else if (leaveType != 'UnPaid Leave') {
        throw Exception('Invalid leave type');
      }

      transaction.update(balanceRef, updates);

      transaction.update(requestRef, {
        'status': 'Approved',
        'deductedCarryForward': carryDeducted,
        'deductedCurrent': currentDeducted,
        'approvedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // REJECT: Change status only. Never touch leave balance.
  Future<void> rejectLeaveRequest(String requestId) async {
    final requestRef = FirebaseFirestore.instance
        .collection('leave_requests')
        .doc(requestId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(requestRef);

      if (!snapshot.exists) {
        throw Exception('Leave request not found');
      }

      if (snapshot.data()?['status'] != 'Pending') {
        throw Exception('Only Pending requests can be rejected');
      }

      transaction.update(requestRef, {
        'status': 'Rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> approveBalanceTransaction({
    required String requestId,
    required String uid,
    required String leaveType,
    required double days,
  }) async {
    final firestore = FirebaseFirestore.instance;

    final requestRef = firestore.collection('leave_requests').doc(requestId);
    final balanceRef = firestore.collection('toatl_leave').doc(uid);

    await firestore.runTransaction((transaction) async {
      final requestSnapshot = await transaction.get(requestRef);
      final balanceSnapshot = await transaction.get(balanceRef);

      if (!requestSnapshot.exists || !balanceSnapshot.exists) {
        throw Exception('Leave request or balance not found');
      }

      final request = requestSnapshot.data()!;
      final balance = balanceSnapshot.data()!;

      if (request['status'] == 'Approved') {
        throw Exception('Already Approved');
      }

      double currentCL = _leaveNumber(balance['Cl']);
      double currentSL = _leaveNumber(balance['Sl']);
      double currentCoff = _leaveNumber(balance['coffCl']);

      double carryCL = _leaveNumber(balance['carryForwardCl']);
      double carrySL = _leaveNumber(balance['carryForwardSl']);

      double deductCarry = 0;
      double deductCurrent = 0;

      final now = DateTime.now();

      final carryForwardActive =
          balance['carryForwardExpired'] != true &&
          balance['carryForwardYear'] == 2026 &&
          now.isBefore(DateTime(2027, 4, 1));

      Map<String, dynamic> updates = {};

      if (leaveType == 'Casual Leave' || leaveType == 'Sick Leave') {
        double currentBalance = leaveType == 'Casual Leave'
            ? currentCL
            : currentSL;

        double carryBalance = leaveType == 'Casual Leave' ? carryCL : carrySL;

        double usableCarry = carryForwardActive ? carryBalance : 0;

        double totalAvailable = currentBalance + usableCarry;

        if (days > totalAvailable) {
          throw Exception(
            'Only ${_formatBalance(totalAvailable)} days available',
          );
        }

        deductCarry = days < usableCarry ? days : usableCarry;
        deductCurrent = days - deductCarry;

        if (leaveType == 'Casual Leave') {
          updates['carryForwardCl'] = _formatBalance(carryCL - deductCarry);

          updates['Cl'] = _formatBalance(currentCL - deductCurrent);
        } else {
          updates['carryForwardSl'] = _formatBalance(carrySL - deductCarry);

          updates['Sl'] = _formatBalance(currentSL - deductCurrent);
        }
      } else if (leaveType == 'C-OFF' || leaveType == 'COFF') {
        if (days > currentCoff) {
          throw Exception(
            'Only ${_formatBalance(currentCoff)} C-OFF available',
          );
        }

        updates['coffCl'] = _formatBalance(currentCoff - days);
      } else if (leaveType != 'UnPaid Leave') {
        throw Exception('Invalid leave type: $leaveType');
      }

      transaction.update(balanceRef, updates);

      transaction.update(requestRef, {
        'status': 'Approved',
        'deductedCarryForward': deductCarry,
        'deductedCurrent': deductCurrent,
        'approvedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteLeaveRequest(String requestId, String status) async {
    try {
      final shouldDelete = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text("Delete Leave Request"),
          content: const Text(
            "Are you sure you want to delete this leave request? "
            "This action cannot be undone.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text("Delete"),
            ),
          ],
        ),
      );

      if (shouldDelete != true || !mounted) return;

      await FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Leave request deleted successfully")),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to delete leave request: $e")),
      );
    }
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = const Color(0xFF334155),
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icon, size: 21, color: color),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        trailing: title == 'Dashboard'
            ? const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: Color(0xFF94A3B8),
              )
            : null,
      ),
    );
  }

  void openAddHolidayDialog() {
    showDialog(
      context: context,
      builder: (context) => const AddHolidayDialog(),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    const navy = Color(0xFF1D365F);
    const blue = Color(0xFF24518A);
    const bg = Color(0xFFF3F6FB);

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      backgroundColor: bg,
      elevation: 8,
      child: SafeArea(
        child: Column(
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: const BoxDecoration(color: navy),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.verified_user_outlined,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enquad Leave',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'ADMIN PANEL',
                              style: TextStyle(
                                color: Color(0xFFD5DFEF),
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF294B85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'ADMIN',
                          style: TextStyle(
                            color: Color(0xFF5B9BFF),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Administrator',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Manage your team',
                            style: TextStyle(
                              color: Color(0xFFD5DFEF),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // MENU
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                children: [
                  _drawerSectionTitle('LEAVE MANAGEMENT'),

                  // LEAVE MANAGEMENT CARD
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        _drawerItem(
                          context,
                          icon: Icons.history_rounded,
                          title: 'C-OFF',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HRCOffScreen(),
                              ),
                            );
                          },
                        ),

                        _drawerItem(
                          context,
                          icon: Icons.person_add_alt_1_outlined,
                          title: 'Create Account',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SignupScreen(),
                              ),
                            );
                          },
                        ),

                        _drawerItem(
                          context,
                          icon: Icons.access_time_rounded,
                          title: 'Leave History',
                          // active: true,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminLeaveScreen(),
                              ),
                            );
                          },
                        ),

                        // _drawerItem(
                        //   context,
                        //   icon: Icons.home_work_outlined,
                        //   title: 'Assign WFH',
                        //   onTap: () {
                        //     Navigator.pop(context);
                        //     Navigator.push(
                        //       context,
                        //       MaterialPageRoute(
                        //         builder: (_) => const AssignWFHScreen(),
                        //       ),
                        //     );
                        //   },
                        // ),
                        _drawerItem(
                          context,
                          icon: Icons.fact_check_outlined,
                          title: 'WFH Requests',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const WFHRequestsScreen(),
                              ),
                            );
                          },
                        ),

                        _drawerItem(
                          context,
                          icon: Icons.people_outline_rounded,
                          title: 'All Employee Leave Details',
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AllEmployeeLeaveDetailsScreenExcel(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  _drawerSectionTitle('ADMIN TOOLS'),

                  // ADMIN TOOLS CARD
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: _drawerItem(
                      context,
                      icon: Icons.calendar_month_outlined,
                      title: 'Add Holiday',
                      onTap: () {
                        openAddHolidayDialog();
                      },
                    ),
                  ),
                ],
              ),
            ),

            // LOGOUT
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: _drawerItem(
                context,
                icon: Icons.logout_rounded,
                title: 'Logout',
                color: const Color(0xFFEF4444),
                //  backgroundColor: const Color(0xFFFFEEEE),
                onTap: () async {
                  Navigator.pop(context);

                  bool? shouldLogout = await showDialog<bool>(
                    context: context,
                    barrierDismissible: true,
                    builder: (context) {
                      return _logoutDialog(context);
                    },
                  );

                  if (shouldLogout == true) {
                    await logout();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SECTION TITLE
  Widget _drawerSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 1, bottom: 7),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF718096),
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // // DRAWER ITEM
  // Widget _drawerItem(
  //   BuildContext context, {
  //   required IconData icon,
  //   required String title,
  //   required VoidCallback onTap,
  //   bool active = false,
  //   Color color = const Color(0xFF17345F),
  //   Color? backgroundColor,
  // }) {
  //   final itemColor = active ? const Color(0xFF24518A) : color;

  //   return Padding(
  //     padding: const EdgeInsets.symmetric(vertical: 2),
  //     child: Material(
  //       color: active
  //           ? const Color(0xFFE8EFFB)
  //           : backgroundColor ?? Colors.transparent,
  //       borderRadius: BorderRadius.circular(11),
  //       child: InkWell(
  //         onTap: onTap,
  //         borderRadius: BorderRadius.circular(11),
  //         child: SizedBox(
  //           height: 42,
  //           child: Row(
  //             children: [
  //               if (active)
  //                 Container(
  //                   width: 3,
  //                   height: 26,
  //                   margin: const EdgeInsets.only(right: 10),
  //                   decoration: BoxDecoration(
  //                     color: const Color(0xFF24518A),
  //                     borderRadius: BorderRadius.circular(5),
  //                   ),
  //                 )
  //               else
  //                 const SizedBox(width: 13),

  //               Icon(
  //                 icon,
  //                 size: 17,
  //                 color: itemColor,
  //               ),

  //               const SizedBox(width: 12),

  //               Expanded(
  //                 child: Text(
  //                   title,
  //                   style: TextStyle(
  //                     fontSize: 12,
  //                     fontWeight: active
  //                         ? FontWeight.w600
  //                         : FontWeight.w500,
  //                     color: itemColor,
  //                   ),
  //                 ),
  //               ),

  //               const SizedBox(width: 8),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }
  // ================= DRAWER ITEM =================

  // Widget _drawerItem(
  //   BuildContext context, {
  //   required IconData icon,
  //   required String title,
  //   required VoidCallback onTap,
  //   Color color = const Color(0xFF334155),
  //   Color? backgroundColor,
  // }) {
  //   return Padding(
  //     padding: const EdgeInsets.symmetric(
  //       horizontal: 2,
  //       vertical: 3,
  //     ),
  //     child: Material(
  //       color: backgroundColor ?? Colors.transparent,
  //       borderRadius: BorderRadius.circular(12),
  //       child: InkWell(
  //         onTap: onTap,
  //         borderRadius: BorderRadius.circular(12),
  //         child: Container(
  //           constraints: const BoxConstraints(minHeight: 49),
  //           padding: const EdgeInsets.symmetric(
  //             horizontal: 13,
  //             vertical: 11,
  //           ),
  //           child: Row(
  //             children: [
  //               Icon(
  //                 icon,
  //                 size: 21,
  //                 color: color,
  //               ),

  //               const SizedBox(width: 14),

  //               Expanded(
  //                 child: Text(
  //                   title,
  //                   style: TextStyle(
  //                     fontSize: 13,
  //                     fontWeight: FontWeight.w600,
  //                     color: color,
  //                   ),
  //                 ),
  //               ),

  //               if (backgroundColor == null)
  //                 const Icon(
  //                   Icons.chevron_right_rounded,
  //                   size: 18,
  //                   color: Color(0xFFB0BAC8),
  //                 ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _logoutDialog(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.12),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 58,
              width: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFDC2626),
                size: 27,
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              "Logout?",
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Color(0xFF172033),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              "Are you sure you want to logout from your account?",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF6B7280),
              ),
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context, false);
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
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context, true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        "Logout",
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget leaveCalendar() {
    return StreamBuilder<QuerySnapshot>(
      stream: selectedUid == null
          ? FirebaseFirestore.instance
                .collection('leave_requests')
                .where('status', isEqualTo: 'Approved')
                .snapshots()
          : FirebaseFirestore.instance
                .collection('leave_requests')
                .where('uid', isEqualTo: selectedUid)
                .where('status', isEqualTo: 'Approved')
                .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF6D28D9)),
          );
        }

        final leaveDocs = snapshot.data!.docs;

        final Map<DateTime, List<String>> leaveDays = {};

        for (final doc in leaveDocs) {
          final data = doc.data() as Map<String, dynamic>;

          final from = (data['fromDate'] as Timestamp).toDate();
          final to = (data['toDate'] as Timestamp).toDate();

          DateTime current = DateTime(from.year, from.month, from.day);

          final end = DateTime(to.year, to.month, to.day);

          while (!current.isAfter(end)) {
            final date = DateTime(current.year, current.month, current.day);

            leaveDays.putIfAbsent(date, () => []);

            leaveDays[date]!.add(
              data['employeeName']?.toString() ?? 'Employee',
            );

            current = current.add(const Duration(days: 1));
          }
        }

        return TableCalendar(
          firstDay: DateTime(2020),
          lastDay: DateTime(2030),
          focusedDay: DateTime.now(),

          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: const Color(0xFF6D28D9),
              shape: BoxShape.circle,
            ),

            selectedDecoration: BoxDecoration(
              color: const Color(0xFF6D28D9),
              shape: BoxShape.circle,
            ),
          ),

          calendarBuilders: CalendarBuilders(
            defaultBuilder: (context, day, focusedDay) {
              final date = DateTime(day.year, day.month, day.day);

              final employees = leaveDays[date];

              if (employees != null && employees.isNotEmpty) {
                return Container(
                  margin: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${day.day}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              return null;
            },
          ),
        );
      },
    );
  }

  // Safely read employee names because some Firestore user documents
  // may not contain the optional `name` field.
  String _getUserName(dynamic user) {
    Map<String, dynamic> data = {};

    if (user is DocumentSnapshot) {
      final rawData = user.data();
      if (rawData is Map<String, dynamic>) {
        data = rawData;
      }
    } else if (user is Map<String, dynamic>) {
      data = user;
    }

    final value =
        data['name'] ??
        data['fullName'] ??
        data['employeeName'] ??
        data['displayName'];

    final name = value?.toString().trim() ?? '';
    return name.isEmpty ? 'Unknown Employee' : name;
  }

  Future<void> getUsers() async {
    QuerySnapshot snap = await FirebaseFirestore.instance
        .collection('users')
        .get();

    setState(() {
      users = snap.docs;
    });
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
                  title: Text(punch['type']),
                  subtitle: Text(time.toString()),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> getLeaveData(String uid) async {
    try {
      if (uid.isEmpty) return;

      DocumentSnapshot leaveDoc = await FirebaseFirestore.instance
          .collection('toatl_leave')
          .doc(uid)
          .get();

      if (!leaveDoc.exists) return;

      final data = leaveDoc.data() as Map<String, dynamic>;

      // CURRENT REMAINING BALANCE
      double cl = double.tryParse(data['Cl'].toString()) ?? 0.0;
      double sl = double.tryParse(data['Sl'].toString()) ?? 0.0;
      double coff = double.tryParse(data['coffCl'].toString()) ?? 0.0;
      double remaining = cl + sl + coff;

      // USED LEAVE FROM APPROVED REQUESTS
      QuerySnapshot snap = await FirebaseFirestore.instance
          .collection('leave_requests')
          .where('uid', isEqualTo: uid)
          .where('status', isEqualTo: 'Approved')
          .get();

      double used = 0.0;

      for (var doc in snap.docs) {
        final days = doc['days'];

        if (days is num) {
          used += days.toDouble();
        } else {
          used += double.tryParse(days.toString()) ?? 0.0;
        }
      }

      setState(() {
        // FIXED YEARLY POLICY
        totalLeave = 13;

        clLeave = cl;
        slLeave = sl;
        coffLeave = coff;
        usedLeave = used;

        remainingLeave = remaining;
      });
    } catch (e) {
      print("ERROR = $e");
    }
  }

  Future<void> markAllRead() async {
    QuerySnapshot snap = await FirebaseFirestore.instance
        .collection('notifications')
        .where('role', isEqualTo: 'admin')
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in snap.docs) {
      await doc.reference.update({"isRead": true});
    }
  }

  void testEmail() async {
    try {
      final response = await emailjs
          .send('service_90wr32y', 'template_b04xilb', {
            'email': 'siddheshwarshingare1999@gmail.com',
            'title': 'TEST SUBJECT',
            'name': 'TEST MESSAGE',
          }, emailjs.Options(publicKey: '8erlfJzc6WZtfnz0o'));

      print("SUCCESS = ${response.text}");
    } catch (e) {
      print("ERROR = $e");
    }
  }

  String formatLeave(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toString();
  }

  Future<void> approveLeave(
    String requestId,
    String uid,
    String leaveType,
    double days,
    String currentStatus,
  ) async {
    try {
      if (currentStatus == "Approved") {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Already Approved")));
        return;
      }

      // ============================================================
      // GET CURRENT LEAVE BALANCE
      // ============================================================

      DocumentSnapshot balanceDoc = await FirebaseFirestore.instance
          .collection('toatl_leave')
          .doc(uid)
          .get();

      if (!balanceDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Leave balance not found")),
        );
        return;
      }

      // IMPORTANT:
      // Firestore values are strings:
      // Cl = "1"
      // Sl = "6.5"
      //
      // Therefore use DOUBLE, not INT.

      double cl = double.tryParse(balanceDoc['Cl'].toString()) ?? 0.0;
      double sl = double.tryParse(balanceDoc['Sl'].toString()) ?? 0.0;
      double coff = double.tryParse(balanceDoc['coffCl'].toString()) ?? 0.0;

      print("Current CL = $cl");
      print("Current coff= $coff");
      print("Current SL = $sl");
      print("Requested Days = $days");

      // ============================================================
      // DEDUCT LEAVE
      // ============================================================

      if (leaveType == "Casual Leave") {
        if (days > cl) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Only ${formatLeave(cl)} CL available")),
          );
          return;
        }

        double newCl = cl - days;

        await FirebaseFirestore.instance
            .collection('toatl_leave')
            .doc(uid)
            .update({"Cl": formatLeave(newCl)});
      }

      if (leaveType == "Sick Leave") {
        if (days > sl) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Only ${formatLeave(sl)} SL available")),
          );
          return;
        }

        double newSl = sl - days;

        await FirebaseFirestore.instance
            .collection('toatl_leave')
            .doc(uid)
            .update({"Sl": formatLeave(newSl)});
      }
      // ============================================================
      // DEDUCT COFF
      // ============================================================

      if (leaveType == "C-OFF" || leaveType == "COFF") {
        if (days > coff) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Only ${formatLeave(coff)} COFF available")),
          );
          return;
        }

        double newCoff = coff - days;

        await FirebaseFirestore.instance
            .collection('toatl_leave')
            .doc(uid)
            .update({"coffCl": formatLeave(newCoff)});
      }

      // ============================================================
      // UPDATE REQUEST STATUS
      // ============================================================

      await FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId)
          .update({"status": "Approved"});

      // ============================================================
      // FIRESTORE NOTIFICATION
      // ============================================================

      // ============================================================
      // ADD IN-APP NOTIFICATION + CLOUDFLARE PUSH
      // ============================================================

      final notificationRef = await FirebaseFirestore.instance
          .collection('notifications')
          .add({
            "createdByUid": FirebaseAuth.instance.currentUser!.uid,
            "uid": uid,
            "role": "employee",
            "title": "Leave Approved",
            "body": "Your leave request approved",
            "isRead": false,
            "createdAt": Timestamp.now(),
          });

      // Send push notification to the employee.
      final pushSent = await NotificationService.sendPushForNotification(
        notificationRef.id,
      );

      debugPrint("APPROVAL PUSH SENT = $pushSent");

      // ============================================================
      // GET LEAVE DATA
      // ============================================================

      DocumentSnapshot leaveDoc = await FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId)
          .get();

      final leaveData = leaveDoc.data() as Map<String, dynamic>;

      // ============================================================
      // EMAIL
      // ============================================================

      await emailjs.send(
        'service_90wr32y',
        'template_b04xilb',
        {
          'employee_name': leaveData['employeeName'],

          //   'employee_email': "siddheshwar.shingare@en3.ca",
          'employee_email': leaveData['employeeEmail'],
          'leave_type': leaveData['leaveType'],

          'from_date': (leaveData['fromDate'] as Timestamp)
              .toDate()
              .toString()
              .split(' ')[0],

          'to_date': (leaveData['toDate'] as Timestamp)
              .toDate()
              .toString()
              .split(' ')[0],

          'days': leaveData['days'].toString(),

          //  'status': "Approved",
          'approved': true,
          'rejected': false,
        },

        //  publicKey: '8erlfJzc6WZtfnz0o',
        //  privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
        emailjs.Options(
          publicKey: '8erlfJzc6WZtfnz0o',
          privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
        ),
      );

      // ============================================================
      // SUCCESS
      // ============================================================

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Leave Approved")));
    } catch (e) {
      print("APPROVE ERROR: $e");

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> rejectLeave(
    String requestId,
    String uid,
    String leaveType,
    double days,
    String currentStatus,
  ) async {
    try {
      // ============================================================
      // ALREADY REJECTED
      // ============================================================
      print('tttttttttttttttttttttttttttttttttttttttttt$leaveType');
      if (currentStatus == "Rejected") {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Already Rejected")));

        return;
      }

      // ============================================================
      // IF PREVIOUSLY APPROVED
      // RESTORE THE LEAVE BALANCE
      // ============================================================

      if (currentStatus == "Approved") {
        DocumentSnapshot balanceDoc = await FirebaseFirestore.instance
            .collection('toatl_leave')
            .doc(uid)
            .get();

        if (!balanceDoc.exists) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Leave balance not found")),
          );

          return;
        }

        // IMPORTANT:
        // Use DOUBLE because values can be 0.5, 6.5 etc.

        double cl = double.tryParse(balanceDoc['Cl'].toString()) ?? 0.0;

        double sl = double.tryParse(balanceDoc['Sl'].toString()) ?? 0.0;
        double coff = double.tryParse(balanceDoc['coffCl'].toString()) ?? 0.0;

        // ==========================================================
        // RESTORE CASUAL LEAVE
        // ==========================================================

        if (leaveType == "Casual Leave") {
          double newCl = cl + days;

          await FirebaseFirestore.instance
              .collection('toatl_leave')
              .doc(uid)
              .update({"Cl": newCl.toString()});
        }

        // ==========================================================
        // RESTORE SICK LEAVE
        // ==========================================================

        if (leaveType == "Sick Leave") {
          double newSl = sl + days;

          await FirebaseFirestore.instance
              .collection('toatl_leave')
              .doc(uid)
              .update({"Sl": newSl.toString()});
        }

        if (leaveType == "C-OFF" || leaveType == "COFF") {
          double newCoff = coff + days;

          await FirebaseFirestore.instance
              .collection('toatl_leave')
              .doc(uid)
              .update({"coffCl": formatLeave(newCoff)});
        }
      }
      // ==========================================================
      // RESTORE COFF
      // ==========================================================

      // ============================================================
      // UPDATE LEAVE REQUEST
      // ============================================================

      await FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId)
          .update({"status": "Rejected"});

      // ============================================================
      // ADD IN-APP NOTIFICATION + CLOUDFLARE PUSH
      // ============================================================

      final notificationRef = await FirebaseFirestore.instance
          .collection('notifications')
          .add({
            "createdByUid": FirebaseAuth.instance.currentUser!.uid,
            "uid": uid,
            "role": "employee",
            "title": "Leave Rejected",
            "body": "Your leave request was rejected.",
            "isRead": false,
            "createdAt": Timestamp.now(),
          });

      // Send push notification to the employee.
      final pushSent = await NotificationService.sendPushForNotification(
        notificationRef.id,
      );

      debugPrint("REJECTION PUSH SENT = $pushSent");

      // ============================================================
      // GET UPDATED LEAVE REQUEST
      // ============================================================

      DocumentSnapshot leaveDoc = await FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId)
          .get();

      if (!leaveDoc.exists) {
        throw Exception("Leave request not found");
      }

      final leaveData = leaveDoc.data() as Map<String, dynamic>;

      // ============================================================
      // SEND EMAIL
      // ============================================================

      await emailjs.send(
        'service_90wr32y',
        'template_b04xilb',
        {
          'employee_name': leaveData['employeeName'],

          'employee_email': leaveData['employeeEmail'],
          // 'employee_email': "siddheshwar.shingare@en3.ca",
          'leave_type': leaveData['leaveType'],

          'from_date': (leaveData['fromDate'] as Timestamp)
              .toDate()
              .toString()
              .split(' ')[0],

          'to_date': (leaveData['toDate'] as Timestamp)
              .toDate()
              .toString()
              .split(' ')[0],

          'days': leaveData['days'].toString(),
          'approved': false,
          'rejected': true,
          // 'status': 'Rejected',

          // IMPORTANT
        },

        emailjs.Options(
          publicKey: '8erlfJzc6WZtfnz0o',
          privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
        ),
      );

      // ============================================================
      // REFRESH LEAVE SUMMARY
      // ============================================================

      if (selectedUid != null) {
        await getLeaveData(selectedUid!);
      }

      // ============================================================
      // SUCCESS MESSAGE
      // ============================================================

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Leave Rejected")));
      }
    } catch (e) {
      debugPrint("REJECT LEAVE ERROR: $e");

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to reject leave: $e")));
      }
    }
  } // Future<void> rejectLeave(String requestId, String status) async {
  // Future<void> rejectLeave(String requestId, String status) async {
  // Future<void> rejectLeave(String requestId, String status) async {
  //   if (status == "Rejected") {
  //     return;
  //   }

  //   await FirebaseFirestore.instance
  //       .collection('leave_requests')
  //       .doc(requestId)
  //       .update({"status": "Rejected"});

  //   ScaffoldMessenger.of(
  //     context,
  //   ).showSnackBar(const SnackBar(content: Text("Leave Rejected")));
  // }
  Widget attendanceWidget() {
    return StreamBuilder<QuerySnapshot>(
      stream: selectedUid == null
          ? FirebaseFirestore.instance
                .collection('attendance')
                .orderBy('date', descending: true)
                .snapshots()
          : FirebaseFirestore.instance
                .collection('attendance')
                .where('uid', isEqualTo: selectedUid)
                .orderBy('date', descending: true)
                .snapshots(),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Text("No Attendance Found");
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: docs.length,

          itemBuilder: (context, index) {
            var data = docs[index];

            return Card(
              child: ListTile(
                title: Text(data['employeeName']),

                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Date: ${data['date']}"),
                    Text("Working Hours: ${data['workingHours']}"),
                  ],
                ),

                trailing: IconButton(
                  icon: const Icon(Icons.visibility),

                  onPressed: () {
                    showPunchDetails(context, data.id);
                  },
                ),
              ),
            );
          },
        );
      },
    );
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

  Widget _buildSummaryItem({
    required String title,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 3),

        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF8A8FA3),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildLeaveDetail({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: const Color(0xFF6D28D9)),

        const SizedBox(width: 7),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF8A8FA3),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF374151),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String formatSelectedDates(
    dynamic selectedDates,
    Map<String, dynamic>? data,
  ) {
    List<DateTime> dates = [];

    if (selectedDates is List) {
      for (final date in selectedDates) {
        if (date is Timestamp) {
          dates.add(date.toDate());
        } else if (date is DateTime) {
          dates.add(date);
        }
      }
    }

    // Fallback for older documents
    if (dates.isEmpty && data != null) {
      final fromDate = data['fromDate'];
      final toDate = data['toDate'];

      if (fromDate is Timestamp) {
        dates.add(fromDate.toDate());
      }

      if (toDate is Timestamp &&
          (dates.isEmpty || toDate.toDate() != dates.first)) {
        dates.add(toDate.toDate());
      }
    }

    dates.sort((a, b) => a.compareTo(b));

    return dates
        .map((date) => DateFormat('dd MMM yyyy').format(date))
        .join(', ');
  }

  String formatLeaveDate(dynamic fromValue, dynamic toValue) {
    if (fromValue is! Timestamp || toValue is! Timestamp) {
      return "Date not available";
    }

    final from = fromValue.toDate();
    final to = toValue.toDate();

    String formatDate(DateTime date) {
      const months = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "May",
        "Jun",
        "Jul",
        "Aug",
        "Sep",
        "Oct",
        "Nov",
        "Dec",
      ];

      return "${date.day} ${months[date.month - 1]} ${date.year}";
    }

    return "${formatDate(from)} → ${formatDate(to)}";
  }

  Widget _bottomNavItem({
    required IconData icon,
    required String label,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    final color = selected ? Colors.orange : const Color(0xFF687284);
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
                color: color,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.08),
            blurRadius: 18,
            offset: const Offset(0, -5),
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
                onTap: () {},
              ),
              _bottomNavItem(
                icon: Icons.calendar_month_rounded,
                label: "Calendar",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminCalendarScreen(),
                    ),
                  );
                },
              ),
              _bottomNavItem(
                icon: Icons.access_time_outlined,
                label: "C-OFF",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HRCOffScreen()),
                  );
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(
                  //     builder: (context) => AdminAttendanceScreen(),
                  //   ),
                  // );
                },
              ),
              // _bottomNavItem(
              //   icon: Icons.access_time_outlined,
              //   label: "Attendance",
              //   onTap: () {
              //     ScaffoldMessenger.of(context).showSnackBar(
              //       const SnackBar(
              //         content: Text("Attendance Screen Coming Soon"),
              //       ),
              //     );
              //     // Navigator.push(
              //     //   context,
              //     //   MaterialPageRoute(
              //     //     builder: (context) => AdminAttendanceScreen(),
              //     //   ),
              //     // );
              //   },
              // ),
              _bottomNavItem(
                icon: Icons.event_repeat_rounded,
                label: "Weekly Off",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ManageWeeklyOffScreen(),
                    ),
                  );
                },
              ),

              // _bottomNavItem(
              //   icon: Icons.person_outline_rounded,
              //   label: "Profile",
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(builder: (_) => const ProfileScreen()),
              //     );
              //   },
              // ),
              // _bottomNavItem(
              //   icon: Icons.person_outline_rounded,
              //   label: "C-OFF",
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(builder: (_) => const HRCOffScreen()),
              //     );
              //   },
              // ),
              // _bottomNavItem(
              //   icon: Icons.person_outline_rounded,
              //   label: "Create",
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(builder: (_) => const SignupScreen()),
              //     );
              //   },
              // ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SELECTED EMPLOYEE LEAVE HISTORY
  // Shows all statuses for the selected employee. Pending actions
  // remain exclusively in the Pending Leave Requests section.
  // ============================================================
  Widget _buildEmployeeLeaveHistory() {
    if (selectedUid == null || selectedUid!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('leave_requests')
            .where('uid', isEqualTo: selectedUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _historyPanel(
              title: 'Employee Leave History',
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: Text('Unable to load leave history.'),
              ),
            );
          }

          if (!snapshot.hasData) {
            return _historyPanel(
              title: 'Employee Leave History',
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF6D28D9)),
                ),
              ),
            );
          }

          final docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aCreated = aData['createdAt'];
            final bCreated = bData['createdAt'];
            final aDate = aCreated is Timestamp
                ? aCreated.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            final bDate = bCreated is Timestamp
                ? bCreated.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            return bDate.compareTo(aDate);
          });

          int approvedCount = 0;
          int rejectedCount = 0;
          int pendingCount = 0;
          for (final doc in docs) {
            final status =
                ((doc.data() as Map<String, dynamic>)['status'] ?? '')
                    .toString()
                    .toLowerCase();
            if (status == 'approved') approvedCount++;
            if (status == 'rejected') rejectedCount++;
            if (status == 'pending') pendingCount++;
          }

          final employeeName =
              users
                  .where((user) => user.id == selectedUid)
                  .map((user) => _getUserName(user))
                  .firstOrNull ??
              'Selected Employee';

          return _historyPanel(
            title: 'Employee Leave History',
            subtitle: employeeName,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _historyCount(
                        'Approved',
                        approvedCount,
                        const Color(0xFF15803D),
                        const Color(0xFFDCFCE7),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: _historyCount(
                        'Rejected',
                        rejectedCount,
                        const Color(0xFFDC2626),
                        const Color(0xFFFEE2E2),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: _historyCount(
                        'Pending',
                        pendingCount,
                        const Color(0xFFD97706),
                        const Color(0xFFFEF3C7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (docs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No leave history found for this employee.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF8A8FA3),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                else
                  ...docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final status = (data['status'] ?? 'Pending').toString();
                    final normalizedStatus = status.toLowerCase();
                    final Color statusColor = normalizedStatus == 'approved'
                        ? const Color(0xFF15803D)
                        : normalizedStatus == 'rejected'
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFD97706);
                    final Color statusBg = normalizedStatus == 'approved'
                        ? const Color(0xFFDCFCE7)
                        : normalizedStatus == 'rejected'
                        ? const Color(0xFFFEE2E2)
                        : const Color(0xFFFEF3C7);
                    final daysValue = data['days'];
                    final days = daysValue is num
                        ? daysValue.toString()
                        : (daysValue?.toString() ?? '0');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEDEEF3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  data['leaveType']?.toString() ?? 'Leave',
                                  style: const TextStyle(
                                    color: Color(0xFF17133A),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: statusBg,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_month_outlined,
                                size: 15,
                                color: Color(0xFF6D28D9),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  formatLeaveDate(
                                    data['fromDate'],
                                    data['toDate'],
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFF596174),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '$days ${days == '1' ? 'day' : 'days'}',
                                style: const TextStyle(
                                  color: Color(0xFF374151),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if ((data['reason']?.toString() ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              data['reason'].toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF8A8FA3),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _historyPanel({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF17133A),
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xFF8A8FA3),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _historyCount(
    String label,
    int count,
    Color foreground,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: foreground,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: _bottomNavigationBar(),
      backgroundColor: const Color(0xFFF7F8FC),
      drawer: _buildDrawer(context),

      // ============================================================
      // APP BAR
      // ============================================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: const Color.fromRGBO(255, 255, 255, 1),

        title: const Text(
          "Employee Leave Requests",
          style: TextStyle(
            color: Color(0xFF17133A),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),

        actions: [
          // ----------------------------------------------------------
          // LOGOUT
          // ----------------------------------------------------------
          // IconButton(
          //   onPressed: logout,
          //   tooltip: "Logout",
          //   icon: Container(
          //     width: 35,
          //     height: 35,
          //     decoration: BoxDecoration(
          //       color: const Color(0xFFF0E9FF),
          //       borderRadius: BorderRadius.circular(12),
          //     ),
          //     child: const Icon(
          //       Icons.logout_rounded,
          //       color: Color(0xFF6D28D9),
          //       size: 18,
          //     ),
          //   ),
          // ),

          // ----------------------------------------------------------
          // NOTIFICATIONS
          // ----------------------------------------------------------
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('role', isEqualTo: 'admin')
                .where('isRead', isEqualTo: false)
                .snapshots(),

            builder: (context, snapshot) {
              int count = snapshot.data?.docs.length ?? 0;

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: "Notifications",
                      icon: Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0E9FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: Color(0xFF6D28D9),
                          size: 18,
                        ),
                      ),

                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminNotificationScreen(),
                          ),
                        );

                        setState(() {});
                      },
                    ),

                    if (count > 0)
                      Positioned(
                        right: 2,
                        top: 0,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            count > 99 ? "99+" : count.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),

      // ============================================================
      // BODY
      // ============================================================
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 11),
            // ==========================================================
            // EMPLOYEE DROPDOWN
            // ==========================================================
            // ==========================================================
            // EMPLOYEE DROPDOWN - SEARCH + ALPHABETICAL
            // ==========================================================
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () async {
                  // ------------------------------------------------------
                  // SORT USERS ALPHABETICALLY
                  // ------------------------------------------------------

                  final sortedUsers = List<dynamic>.from(users);

                  sortedUsers.sort((a, b) {
                    final nameA = _getUserName(a).toLowerCase();
                    final nameB = _getUserName(b).toLowerCase();
                    return nameA.compareTo(nameB);
                  });

                  // ------------------------------------------------------
                  // SEARCH DIALOG
                  // ------------------------------------------------------

                  final String? selectedEmployee = await showDialog<String>(
                    context: context,
                    builder: (dialogContext) {
                      String searchText = '';

                      return StatefulBuilder(
                        builder: (context, setDialogState) {
                          // ------------------------------------------------
                          // FILTER EMPLOYEES
                          // ------------------------------------------------

                          final filteredUsers = sortedUsers.where((user) {
                            final name = _getUserName(user).toLowerCase();

                            return name.contains(searchText.toLowerCase());
                          }).toList();

                          return AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            title: const Text(
                              "Select Employee",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF17133A),
                              ),
                            ),

                            content: SizedBox(
                              width: double.maxFinite,
                              height: MediaQuery.of(context).size.height / 1.5,

                              child: Column(
                                children: [
                                  // ==========================================
                                  // SEARCH FIELD
                                  // ==========================================
                                  TextField(
                                    autofocus: true,
                                    onChanged: (value) {
                                      setDialogState(() {
                                        searchText = value;
                                      });
                                    },
                                    decoration: InputDecoration(
                                      hintText: "Search employee...",
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        color: Color(0xFF6D28D9),
                                      ),
                                      suffixIcon: searchText.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(Icons.clear),
                                              onPressed: () {
                                                setDialogState(() {
                                                  searchText = '';
                                                });
                                              },
                                            )
                                          : null,
                                      filled: true,
                                      fillColor: const Color(0xFFF8F7FC),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  // ==========================================
                                  // EMPLOYEE LIST
                                  // ==========================================
                                  Expanded(
                                    child: filteredUsers.isEmpty
                                        ? const Center(
                                            child: Text(
                                              "No employee found",
                                              style: TextStyle(
                                                color: Colors.grey,
                                                fontSize: 14,
                                              ),
                                            ),
                                          )
                                        : ListView.separated(
                                            itemCount: filteredUsers.length,
                                            separatorBuilder: (_, __) =>
                                                const Divider(height: 1),
                                            itemBuilder: (context, index) {
                                              final user = filteredUsers[index];

                                              final String uid = user.id;

                                              final String name = _getUserName(
                                                user,
                                              );

                                              final bool isSelected =
                                                  selectedUid == uid;

                                              return ListTile(
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),

                                                leading: CircleAvatar(
                                                  backgroundColor: const Color(
                                                    0xFFF0E9FF,
                                                  ),
                                                  child: Text(
                                                    name.isNotEmpty
                                                        ? name[0].toUpperCase()
                                                        : "?",
                                                    style: const TextStyle(
                                                      color: Color(0xFF6D28D9),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),

                                                title: Text(
                                                  name,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF17133A),
                                                  ),
                                                ),

                                                trailing: isSelected
                                                    ? const Icon(
                                                        Icons.check_circle,
                                                        color: Color(
                                                          0xFF6D28D9,
                                                        ),
                                                      )
                                                    : null,

                                                onTap: () {
                                                  // Navigator.pop(
                                                  //   dialogContext,
                                                  //   uid,
                                                  // );
                                                  Navigator.pop(
                                                    dialogContext,
                                                    isSelected ? '' : uid,
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                  ),
                                ],
                              ),
                            ),

                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext);
                                },
                                child: const Text("Cancel"),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  );

                  // ------------------------------------------------------
                  // EMPLOYEE SELECTED
                  // ------------------------------------------------------

                  if (selectedEmployee != null && mounted) {
                    setState(() {
                      if (selectedEmployee.isEmpty) {
                        // Deselect employee and show default all-employee data
                        selectedUid = null;

                        // Reset previous employee's leave summary
                        totalLeave = 13;
                        coffLeave = 0;
                        usedLeave = 0;
                        clLeave = 3;
                        slLeave = 10;
                        remainingLeave = 0;
                      } else {
                        // Select employee
                        selectedUid = selectedEmployee;
                      }
                    });

                    if (selectedEmployee.isNotEmpty) {
                      getLeaveData(selectedEmployee);
                    }
                  }
                },

                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: "",

                    labelStyle: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),

                    prefixIcon: Container(
                      height: 40,
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0E9FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Color(0xFF6D28D9),
                        size: 21,
                      ),
                    ),

                    filled: true,
                    fillColor: Colors.white,

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),

                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),

                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                  ),

                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedUid == null
                              ? "Select Employee"
                              : users
                                        .where((user) => user.id == selectedUid)
                                        .map((user) => _getUserName(user))
                                        .firstOrNull ??
                                    "Select Employee",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: selectedUid == null
                                ? FontWeight.w400
                                : FontWeight.w600,
                            color: selectedUid == null
                                ? const Color(0xFF6B7280)
                                : const Color(0xFF17133A),
                          ),
                        ),
                      ),

                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF6D28D9),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ==========================================================
            // LEAVE SUMMARY
            // ==========================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.035),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),

                child: Column(
                  children: [
                    // ----------------------------------------------------
                    // SUMMARY HEADER
                    // ----------------------------------------------------
                    Row(
                      children: [
                        // Container(
                        //   width: 52,
                        //   height: 52,
                        //   decoration: BoxDecoration(
                        //     color: const Color(0xFF6D28D9),
                        //     borderRadius: BorderRadius.circular(16),
                        //   ),
                        //   child: const Icon(
                        //     Icons.event_available_rounded,
                        //     color: Colors.white,
                        //     size: 27,
                        //   ),
                        // ),

                        const SizedBox(width: 14),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Leave Summary",
                              style: TextStyle(
                                color: Color(0xFF17133A),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            SizedBox(height: 3),

                            Text(
                              "Employee leave balance",
                              style: TextStyle(
                                color: Color(0xFF8A8FA3),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),

                        Container(
                          width: 1,
                          height: 42,
                          color: const Color(0xFFE5E7EB),
                        ),
                        const SizedBox(width: 14),

                        _buildSummaryItem(
                          title: "Used",
                          value: "$usedLeave",
                          color: const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 14),

                        Container(
                          width: 1,
                          height: 42,
                          color: const Color(0xFFE5E7EB),
                        ),
                        const SizedBox(width: 14),

                        _buildSummaryItem(
                          title: "Remaining",
                          value: "$remainingLeave",
                          color: const Color(0xFF16A34A),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ----------------------------------------------------
                    // SUMMARY VALUES
                    // ----------------------------------------------------
                    // Row(
                    //   children: [
                    //     // Expanded(
                    //     //   child: _buildSummaryItem(
                    //     //     title: "Total",
                    //     //     value: formatLeave(clLeave + slLeave + coffLeave),

                    //     //     color: const Color(0xFF6D28D9),
                    //     //   ),
                    //     // ),
                    //     Container(
                    //       width: 1,
                    //       height: 42,
                    //       color: const Color(0xFFE5E7EB),
                    //     ),

                    //     Expanded(
                    //       child: _buildSummaryItem(
                    //         title: "Used",
                    //         value: "$usedLeave",
                    //         color: const Color(0xFFF59E0B),
                    //       ),
                    //     ),

                    //     Container(
                    //       width: 1,
                    //       height: 42,
                    //       color: const Color(0xFFE5E7EB),
                    //     ),

                    //     Expanded(
                    //       child: _buildSummaryItem(
                    //         title: "Remaining",
                    //         value: "$remainingLeave",
                    //         color: const Color(0xFF16A34A),
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    // const SizedBox(height: 15),

                    // ----------------------------------------------------
                    // CL / SL
                    // ----------------------------------------------------
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F5FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 17,
                            color: Color(0xFF6D28D9),
                          ),

                          const SizedBox(width: 8),

                          Text(
                            "$clLeave CL",
                            style: const TextStyle(
                              color: Color(0xFF6D28D9),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(width: 8),

                          const Text(
                            "•",
                            style: TextStyle(color: Color(0xFF9CA3AF)),
                          ),

                          const SizedBox(width: 8),

                          Text(
                            "$slLeave SL",
                            style: const TextStyle(
                              color: Color(0xFF6D28D9),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            "•",
                            style: TextStyle(color: Color(0xFF9CA3AF)),
                          ),

                          const SizedBox(width: 8),
                          Text(
                            "$coffLeave COFF",
                            style: const TextStyle(
                              color: Color(0xFF6D28D9),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const Spacer(),
                          const Text(
                            "Available",
                            style: TextStyle(
                              color: Color(0xFF16A34A),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            //   child: Container(
            //     width: double.infinity,
            //     padding: const EdgeInsets.all(12),
            //     decoration: BoxDecoration(
            //       color: Colors.white,
            //       borderRadius: BorderRadius.circular(22),
            //       boxShadow: [
            //         BoxShadow(
            //           color: Colors.black.withOpacity(.035),
            //           blurRadius: 15,
            //           offset: const Offset(0, 5),
            //         ),
            //       ],
            //     ),
            //     child: leaveCalendar(),
            //   ),
            // ),

            // ==========================================================
            // REFRESH + ATTENDANCE
            // ==========================================================
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            //   child: Row(
            //     children: [
            //       // ------------------------------------------------------
            //       // REFRESH
            //       // ------------------------------------------------------
            //       Expanded(
            //         child: ElevatedButton.icon(
            //           onPressed: () {
            //             if (selectedUid == null) {
            //               ScaffoldMessenger.of(context).showSnackBar(
            //                 const SnackBar(
            //                   content: Text("Please select an employee first"),
            //                 ),
            //               );
            //               return;
            //             }

            //             getLeaveData(selectedUid!);
            //           },

            //           icon: const Icon(Icons.refresh_rounded, size: 19),

            //           label: const Text(
            //             "Refresh",
            //             style: TextStyle(fontWeight: FontWeight.w700),
            //           ),

            //           style: ElevatedButton.styleFrom(
            //             backgroundColor: const Color(0xFF6D28D9),
            //             foregroundColor: Colors.white,
            //             elevation: 0,
            //             minimumSize: const Size(0, 48),

            //             shape: RoundedRectangleBorder(
            //               borderRadius: BorderRadius.circular(14),
            //             ),
            //           ),
            //         ),
            //       ),

            //       const SizedBox(width: 12),

            //       // ------------------------------------------------------
            //       // ATTENDANCE
            //       // ------------------------------------------------------
            //       Expanded(
            //         child: ElevatedButton.icon(
            //           onPressed: () {
            //             Navigator.push(
            //               context,
            //               MaterialPageRoute(
            //                 builder: (_) =>
            //                     AdminAttendanceScreen(selectedUid: selectedUid),
            //               ),
            //             );
            //           },

            //           icon: const Icon(Icons.access_time_rounded, size: 19),

            //           label: const Text(
            //             "Attendance",
            //             style: TextStyle(fontWeight: FontWeight.w700),
            //           ),

            //           style: ElevatedButton.styleFrom(
            //             backgroundColor: const Color(0xFF5B21E8),
            //             foregroundColor: Colors.white,
            //             elevation: 0,
            //             minimumSize: const Size(0, 48),

            //             shape: RoundedRectangleBorder(
            //               borderRadius: BorderRadius.circular(14),
            //             ),
            //           ),
            //         ),
            //       ),
            //     ],
            //   ),
            // ),
            const SizedBox(height: 8),

            // ==========================================================
            // PENDING LEAVE REQUESTS (pending items only)
            // ==========================================================
            Column(
              children: [
                StreamBuilder(
                  stream: selectedUid == null
                      ? FirebaseFirestore.instance
                            .collection('leave_requests')
                            .where('status', isEqualTo: 'Pending')
                            .where('leaveType', isNotEqualTo: 'WFH')
                            .orderBy('createdAt', descending: true)
                            .snapshots()
                      : FirebaseFirestore.instance
                            .collection('leave_requests')
                            .where('uid', isEqualTo: selectedUid)
                            .where('status', isEqualTo: 'Pending')
                            .where('leaveType', isNotEqualTo: 'WFH')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),

                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF6D28D9),
                          ),
                        ),
                      );
                    }

                    final docs = snapshot.data!.docs;

                    if (docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0E9FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.inbox_rounded,
                                color: Color(0xFF6D28D9),
                                size: 34,
                              ),
                            ),

                            const SizedBox(height: 14),

                            const Text(
                              "No Requests Found",
                              style: TextStyle(
                                color: Color(0xFF17133A),
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            const SizedBox(height: 5),

                            const Text(
                              "There are no leave requests to display.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF8A8FA3),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,

                      itemBuilder: (context, index) {
                        final data = docs[index];
                        final employeeEmail = (data['employeeEmail'] ?? '')
                            .toString();

                        final toAdminEmails = List<String>.from(
                          data['toAdminEmails'] ?? [],
                        );

                        final ccEmails = List<String>.from(
                          data['ccEmails'] ?? [],
                        );
                        final DateTime fromDate =
                            (data['fromDate'] as Timestamp).toDate();

                        final bool isOldLeave = fromDate.isBefore(
                          DateTime(
                            DateTime.now().year,
                            DateTime.now().month,
                            DateTime.now().day,
                          ),
                        );

                        final String status = data['status']?.toString() ?? "";

                        final bool isApproved = status == "Approved";
                        final bool isRejected = status == "Rejected";

                        // STATUS COLORS
                        Color statusColor;
                        Color statusBackground;
                        IconData statusIcon;

                        if (isApproved) {
                          statusColor = const Color(0xFF15803D);
                          statusBackground = const Color(0xFFDCFCE7);
                          statusIcon = Icons.check_circle_rounded;
                        } else if (isRejected) {
                          statusColor = const Color(0xFFDC2626);
                          statusBackground = const Color(0xFFFEE2E2);
                          statusIcon = Icons.cancel_rounded;
                        } else {
                          statusColor = const Color(0xFFD97706);
                          statusBackground = const Color(0xFFFEF3C7);
                          statusIcon = Icons.pending_rounded;
                        }

                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(18, 6, 18, 10),

                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(.035),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),

                          child: Theme(
                            data: Theme.of(context).copyWith(
                              dividerColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                            ),

                            child: ExpansionTile(
                              key: PageStorageKey(data.id),

                              initiallyExpanded: false,

                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 7,
                              ),

                              childrenPadding: const EdgeInsets.fromLTRB(
                                15,
                                0,
                                15,
                                15,
                              ),

                              // ==========================================
                              // COLLAPSED HEADER
                              // ==========================================
                              leading: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0E9FF),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: Color(0xFF6D28D9),
                                  size: 24,
                                ),
                              ),

                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      data['employeeName']?.toString() ?? '',

                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,

                                      style: const TextStyle(
                                        color: Color(0xFF17133A),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 5),

                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusBackground,
                                      borderRadius: BorderRadius.circular(20),
                                    ),

                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          statusIcon,
                                          color: statusColor,
                                          size: 12,
                                        ),

                                        const SizedBox(width: 4),

                                        Text(
                                          status,
                                          style: TextStyle(
                                            color: statusColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  data['employeeEmail']?.toString() ?? '',

                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,

                                  style: const TextStyle(
                                    color: Color(0xFF8A8FA3),
                                    fontSize: 11,
                                  ),
                                ),
                              ),

                              // ==========================================
                              // EXPANDED CONTENT
                              // ==========================================
                              children: [
                                // ==========================================
                                // LEAVE DETAILS
                                // ==========================================

                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(13),

                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8F7FC),
                                    borderRadius: BorderRadius.circular(15),
                                  ),

                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // LEAVE TYPE AND DAYS

                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildLeaveDetail(
                                              icon: Icons.category_outlined,
                                              title: "Leave Type",
                                              value: data['leaveType']
                                                  .toString(),
                                            ),
                                          ),

                                          Expanded(
                                            child: _buildLeaveDetail(
                                              icon:
                                                  Icons.calendar_today_rounded,
                                              title: "Days",
                                              value: data['days'].toString(),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 12),
                                      // LEAVE DATE
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.calendar_month_rounded,
                                            size: 17,
                                            color: Color(0xFF6D28D9),
                                          ),

                                          // const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  "Leave Date",
                                                  style: TextStyle(
                                                    color: Color(0xFF8A8FA3),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),

                                                const SizedBox(height: 3),
                                                Text(
                                                  formatSelectedDates(
                                                    (data.data()
                                                        as Map<
                                                          String,
                                                          dynamic
                                                        >?)?['selectedDates'],
                                                    data.data()
                                                        as Map<
                                                          String,
                                                          dynamic
                                                        >?,
                                                  ),
                                                  style: const TextStyle(
                                                    color: Color(0xFF374151),
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                // Text(
                                                //   formatLeaveDate(
                                                //     data['fromDate'],
                                                //     data['toDate'],
                                                //   ),
                                                //   style: const TextStyle(
                                                //     color: Color(0xFF374151),
                                                //     fontSize: 12,
                                                //     fontWeight: FontWeight.w700,
                                                //   ),
                                                // ),

                                                const SizedBox(height: 2),

                                                Text(
                                                  "${data['days'] ?? 0} Days • ${data['leaveDuration'] ?? ''}",
                                                  style: const TextStyle(
                                                    color: Color(0xFF6D28D9),
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),

                                      // ==========================================
                                      // EMAIL RECIPIENTS
                                      // ==========================================
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFEAE7F2),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // const Text(
                                            //   'Email Recipients',
                                            //   style: TextStyle(
                                            //     fontSize: 12,
                                            //     fontWeight: FontWeight.w700,
                                            //     color: Color(0xFF374151),
                                            //   ),
                                            // ),
                                            // const SizedBox(height: 10),

                                            // _buildEmailRow(
                                            //   'Employee',
                                            //   employeeEmail,
                                            // ),
                                            _buildEmailRow(
                                              'To',
                                              toAdminEmails.join(', '),
                                            ),
                                            _buildEmailRow(
                                              'CC',
                                              ccEmails.join(', '),
                                            ),
                                          ],
                                        ),
                                      ),

                                      const SizedBox(height: 12),

                                      const SizedBox(height: 12),

                                      // REASON
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.description_outlined,
                                            size: 17,
                                            color: Color(0xFF6D28D9),
                                          ),

                                          const SizedBox(width: 8),

                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  "Reason",
                                                  style: TextStyle(
                                                    color: Color(0xFF8A8FA3),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),

                                                const SizedBox(height: 2),

                                                Text(
                                                  data['reason']?.toString() ??
                                                      '',
                                                  style: const TextStyle(
                                                    color: Color(0xFF374151),
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 15),

                                // ==========================================
                                // APPROVE / REJECT BUTTONS
                                // ==========================================
                                if (status == 'Pending')
                                  Row(
                                    children: [
                                      // APPROVE BUTTON

                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color.fromARGB(
                                                  255,
                                                  108,
                                                  229,
                                                  153,
                                                ),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            minimumSize: const Size(0, 46),

                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                            ),
                                          ),

                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder: (dialogContext) {
                                                return AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          18,
                                                        ),
                                                  ),

                                                  title: const Row(
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .check_circle_outline_rounded,
                                                        color: Color(
                                                          0xFF16A34A,
                                                        ),
                                                      ),

                                                      SizedBox(width: 10),

                                                      Text("Confirm Approval"),
                                                    ],
                                                  ),

                                                  content: const Text(
                                                    "Are you sure you want to approve this leave?",
                                                  ),

                                                  actions: [
                                                    TextButton(
                                                      onPressed: () {
                                                        Navigator.pop(
                                                          dialogContext,
                                                        );
                                                      },
                                                      child: const Text(
                                                        "Cancel",
                                                        style: TextStyle(
                                                          color: Color(
                                                            0xFF6B7280,
                                                          ),
                                                        ),
                                                      ),
                                                    ),

                                                    ElevatedButton(
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                const Color(
                                                                  0xFF16A34A,
                                                                ),
                                                            foregroundColor:
                                                                Colors.white,
                                                          ),

                                                      onPressed: () async {
                                                        Navigator.pop(
                                                          dialogContext,
                                                        );

                                                        await approveLeave(
                                                          data.id,
                                                          data['uid'],
                                                          data['leaveType'],
                                                          double.parse(
                                                            data['days']
                                                                .toString(),
                                                          ),
                                                          data['status'],
                                                        );
                                                      },

                                                      child: const Text(
                                                        "Approve",
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              },
                                            );
                                          },

                                          icon: const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 18,
                                          ),

                                          label: const Text(
                                            "Approve",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      // REJECT BUTTON
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color.fromARGB(
                                                  255,
                                                  206,
                                                  83,
                                                  83,
                                                ),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            minimumSize: const Size(0, 46),

                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                            ),
                                          ),

                                          onPressed: () {
                                            showDialog(
                                              context: context,
                                              builder: (dialogContext) {
                                                return AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          18,
                                                        ),
                                                  ),

                                                  title: const Row(
                                                    children: [
                                                      Icon(
                                                        Icons.cancel_outlined,
                                                        color: Color(
                                                          0xFFDC2626,
                                                        ),
                                                      ),

                                                      SizedBox(width: 10),

                                                      Text("Reject Leave"),
                                                    ],
                                                  ),

                                                  content: const Text(
                                                    "Are you sure you want to reject this leave?",
                                                  ),

                                                  actions: [
                                                    TextButton(
                                                      onPressed: () {
                                                        Navigator.pop(
                                                          dialogContext,
                                                        );
                                                      },
                                                      child: const Text(
                                                        "Cancel",
                                                        style: TextStyle(
                                                          color: Color(
                                                            0xFF6B7280,
                                                          ),
                                                        ),
                                                      ),
                                                    ),

                                                    ElevatedButton(
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                const Color(
                                                                  0xFFDC2626,
                                                                ),
                                                            foregroundColor:
                                                                Colors.white,
                                                          ),

                                                      onPressed: () async {
                                                        Navigator.pop(
                                                          dialogContext,
                                                        );

                                                        await rejectLeave(
                                                          data.id,
                                                          data['uid'],
                                                          data['leaveType'],
                                                          double.parse(
                                                            data['days']
                                                                .toString(),
                                                          ),
                                                          data['status'],
                                                        );
                                                      },

                                                      child: const Text(
                                                        "Reject",
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              },
                                            );
                                          },

                                          icon: const Icon(
                                            Icons.cancel_outlined,
                                            size: 18,
                                          ),

                                          label: const Text(
                                            "Reject",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                // ==========================================
                                // OLD LEAVE MESSAGE
                                // ==========================================
                                if (isOldLeave) ...[
                                  const SizedBox(height: 10),

                                  Row(
                                    children: const [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        size: 14,
                                        color: Color(0xFFD97706),
                                      ),

                                      SizedBox(width: 5),

                                      Expanded(
                                        child: Text(
                                          "This leave request is from a previous date.",
                                          style: TextStyle(
                                            color: Color(0xFFD97706),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 10),

                                  SizedBox(
                                    width: double.infinity,
                                    height: 44,

                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        deleteLeaveRequest(
                                          data.id,
                                          data['status']?.toString() ?? '',
                                        );
                                      },

                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.red,
                                      ),

                                      label: const Text(
                                        "Delete Request",
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),

                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                          color: Color(0xFFFECACA),
                                        ),

                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),

            // ==========================================================
            // SELECTED EMPLOYEE LEAVE HISTORY
            _buildEmployeeLeaveHistory(),
          ],
        ),
      ),
    );
  }
}
