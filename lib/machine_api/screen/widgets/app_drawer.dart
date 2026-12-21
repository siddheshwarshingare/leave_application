import 'package:flutter/material.dart';

import '../../../screens/signup_screen.dart';
import '../admin/add_holiday_dialog.dart';
import '../admin/all_employee_leave_details_screen_excel.dart';
import '../admin/wfh_request_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const Color primaryColor = Color(0xFF142744);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      width: 280,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // DRAWER HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF102A56), Color(0xFF173867)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Portal',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Management & Tools',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // DRAWER MENU ITEMS
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                children: [
                  _drawerSectionTitle('MANAGEMENT TOOLS'),

                  const SizedBox(height: 6),

                  // MANAGEMENT TOOLS CARD
                  _drawerGroup(
                    children: [
                      _drawerItem(
                        context,
                        icon: Icons.person_add_alt_1_rounded,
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

                  const SizedBox(height: 18),

                  // ADMIN ACTIONS
                  _drawerSectionTitle('ADMIN ACTIONS'),

                  const SizedBox(height: 6),

                  _drawerGroup(
                    children: [
                      _drawerItem(
                        context,
                        icon: Icons.calendar_month_outlined,
                        title: 'Add Holiday',
                        onTap: () {
                          Navigator.pop(context);
                          openAddHolidayDialog(context);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // LOGOUT
            _drawerItem(
              context,
              icon: Icons.logout_rounded,
              title: 'Logout',
              iconColor: Colors.red,
              onTap: () {
                Navigator.pop(context);
                // Implement your logout functionality here.
              },
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // DRAWER GROUP CONTAINER
  Widget _drawerGroup({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2D9F3), width: 1.2),
      ),
      child: Column(children: children),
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

  // ADD HOLIDAY
  void openAddHolidayDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const AddHolidayBottomSheet(),
    );
  }

  // DRAWER ITEM
  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = primaryColor,
  }) {
    return Container(
      color: Colors.transparent,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icon, color: iconColor, size: 22),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: primaryColor,
          ),
        ),
        horizontalTitleGap: 10,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        onTap: onTap,
      ),
    );
  }
}
