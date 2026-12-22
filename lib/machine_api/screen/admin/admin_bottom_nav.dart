import 'package:flutter/material.dart';
import 'package:leave_application/machine_api/screen/admin/weekly_off_screen.dart';
import 'package:leave_application/machine_api/screen/admin/wfh_request_screen.dart';

import 'admin_calendar_screen.dart';
import 'admin_leave_screen.dart';
import 'admin_leave_screen_pend_request.dart';
import 'hr_coff_screen.dart';

class AdminBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final String weekOffLabel;

  const AdminBottomNavBar({
    super.key,
    required this.currentIndex,
    this.weekOffLabel = 'Week-Off',
  });

  static const Color navyColor = Color(0xFF102A56);
  static const Color activeColor = Color(0xFFFFAD42);
  static const Color inactiveColor = Color(0xFFCFD8E6);

  static void onTabTapped(
    int targetIndex,
    int currentIndex,
    BuildContext context, {
    String weekOffLabel = 'Week-Off',
  }) {
    if (targetIndex == currentIndex) return;

    Widget targetScreen;

    switch (targetIndex) {
      case 0:
        targetScreen = const AdminLeaveRequestScreen();
        break;

      case 1:
        targetScreen = const AdminLeaveScreen();
        break;

      case 2:
        targetScreen = const HRCOffScreen();
        break;

      case 3:
        if (weekOffLabel == 'WFH') {
          targetScreen = const WFHRequestsScreen();
        } else {
          targetScreen = const ManageWeeklyOffScreen();
        }
        break;

      case 4:
        targetScreen = const AdminCalendarScreen();
        break;

      default:
        return;
    }

    final route = PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) {
        return targetScreen;
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
    );

    if (targetIndex == 0) {
      Navigator.pushAndRemoveUntil(context, route, (route) => route.isFirst);
    } else {
      Navigator.pushReplacement(context, route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF102A56), Color(0xFF173867)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 76,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Row(
                children: [
                  _bottomNavItem(
                    context,
                    icon: Icons.home_rounded,
                    label: 'Home',
                    index: 0,
                  ),
                  _bottomNavItem(
                    context,
                    icon: Icons.history_rounded,
                    label: 'History',
                    index: 1,
                  ),
                  _bottomNavItem(
                    context,
                    icon: Icons.access_time_rounded,
                    label: 'C-OFF',
                    index: 2,
                  ),
                  _bottomNavItem(
                    context,
                    icon: weekOffLabel == 'WFH'
                        ? Icons.home_work_rounded
                        : Icons.event_repeat_rounded,
                    label: weekOffLabel,
                    index: 3,
                  ),
                  _bottomNavItem(
                    context,
                    icon: Icons.calendar_month_rounded,
                    label: 'Calendar',
                    index: 4,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomNavItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int index,
  }) {
    final bool selected = currentIndex == index;
    return Expanded(
      child: Container(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onTabTapped(
              index,
              currentIndex,
              context,
              weekOffLabel: weekOffLabel,
            ),
            borderRadius: BorderRadius.circular(25),
            splashColor: Colors.white12,
            highlightColor: Colors.white10,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF405C86) : Colors.transparent,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      icon,
                      size: 25,
                      color: selected ? activeColor : inactiveColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: TextStyle(
                      color: selected ? activeColor : inactiveColor,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
