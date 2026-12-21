import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:leave_application/screens/coff_history_screen.dart';
import 'package:leave_application/screens/dashboard_screen.dart';
import 'package:leave_application/screens/leave_details_screen.dart';
import 'package:leave_application/screens/profile_screen.dart';

class LeaveHistoryScreen extends StatefulWidget {
  const LeaveHistoryScreen({super.key});

  @override
  State<LeaveHistoryScreen> createState() => _LeaveHistoryScreenState();
}

class _LeaveHistoryScreenState extends State<LeaveHistoryScreen>
    with SingleTickerProviderStateMixin {
  String selectedStatus = "All";
  final TextEditingController searchController = TextEditingController();

  static const Color dashboardBlue = Color(0xFF2674D9);
  static const Color dashboardPurple = Color(0xFF7546D8);
  static const Color lightBlueAppBar = Color(0xFFE3F2FD);
  static const Color scaffoldBackgroundColor = Color(
    0xFFF0F4F8,
  ); // Distinct background
  static const Color listItemBackgroundColor = Colors.white; // Pure white cards

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _deletePendingLeaveRequest(String requestId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Leave Request',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: const Text(
          'Are you sure you want to delete this pending leave request?',
          style: TextStyle(fontSize: 13, color: Color(0xFF555B6E)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      final requestRef = FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(requestId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(requestRef);

        if (!snapshot.exists) {
          throw Exception('Request not found');
        }

        final data = snapshot.data()!;

        if (data['uid'] != uid) {
          throw Exception('You cannot delete this request');
        }

        if (data['status'] != 'Pending') {
          throw Exception('Only pending requests can be deleted');
        }

        transaction.delete(requestRef);
      });

      if (!mounted) return;

      _showSnackbar('Leave request deleted successfully', Colors.green);
    } catch (e) {
      if (!mounted) return;

      _showSnackbar('Unable to delete request: $e', Colors.redAccent);
    }
  }

  void _showSnackbar(String message, Color bgColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: bgColor,
          margin: const EdgeInsets.all(12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  Widget _leaveInfo({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 13, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 9,
                  color: Color(0xFF8A91A1),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF20263A),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    final bool selected = selectedStatus == status;
    Color color;

    switch (status) {
      case "Approved":
        color = const Color(0xFF16A34A);
        break;

      case "Rejected":
        color = const Color(0xFFDC2626);
        break;

      case "Pending":
        color = const Color(0xFFD97706);
        break;

      default:
        color = dashboardBlue;
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedStatus = status;
          _animationController.reset();
          _animationController.forward();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : const Color(0xFFE4E6EC),
            width: selected ? 1.3 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: AnimatedScale(
          scale: selected ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Text(
            status,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF555B6E),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  String formatLeaveDate(DateTime date) {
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

    return "${date.day.toString().padLeft(2, '0')} "
        "${months[date.month - 1]} "
        "${date.year}";
  }

  String getLeaveDateText(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final from = data["fromDate"];
    final to = data["toDate"];

    if (from == null) return "";

    final DateTime fromDate = from is Timestamp
        ? from.toDate()
        : DateTime.now();

    final DateTime toDate = to is Timestamp ? to.toDate() : fromDate;

    final bool sameDate =
        fromDate.year == toDate.year &&
        fromDate.month == toDate.month &&
        fromDate.day == toDate.day;

    if (sameDate) {
      return formatLeaveDate(fromDate);
    }

    return "${formatLeaveDate(fromDate)} → ${formatLeaveDate(toDate)}";
  }

  String formatLeaveDays(dynamic value) {
    final double days = double.tryParse(value.toString()) ?? 0;

    if (days == days.roundToDouble()) {
      return "${days.toInt()} ${days == 1 ? 'Day' : 'Days'}";
    }

    return "$days Days";
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case "approved":
        return const Color(0xFF16A34A);

      case "rejected":
        return const Color(0xFFDC2626);

      case "pending":
        return const Color(0xFFD97706);

      case "cancelled":
        return const Color(0xFF64748B);

      default:
        return const Color(0xFF64748B);
    }
  }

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
                onTap: () => _onTabTapped(0, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.description_outlined,
                label: "My Leave",
                selected: currentIndex == 1,
                onTap: () => _onTabTapped(1, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.history_rounded,
                label: "C-Off",
                selected: currentIndex == 2,
                onTap: () => _onTabTapped(2, currentIndex),
              ),
              _bottomNavItem(
                context,
                icon: Icons.person_outline_rounded,
                label: "Profile",
                selected: currentIndex == 3,
                onTap: () => _onTabTapped(3, currentIndex),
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

  @override
  Widget build(BuildContext context) {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: scaffoldBackgroundColor, // Distinct background color
      bottomNavigationBar: _bottomNavigationBar(context, 1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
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
          "Leave History",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('leave_requests')
            .where('uid', isEqualTo: uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: dashboardBlue),
              );
            }
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: dashboardBlue.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.event_busy_rounded,
                      size: 26,
                      color: dashboardBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "No Leave Requests Found",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111936),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Your leave history will appear here",
                    style: TextStyle(fontSize: 12, color: Color(0xFF7B8192)),
                  ),
                ],
              ),
            );
          }

          var docs = snapshot.data!.docs;
          List<QueryDocumentSnapshot> filteredDocs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;

            bool matchesStatus =
                selectedStatus == "All" || data["status"] == selectedStatus;

            bool matchesSearch = data["leaveType"]
                .toString()
                .toLowerCase()
                .contains(searchController.text.toLowerCase());

            return matchesStatus && matchesSearch;
          }).toList();

          return FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() {});
                    },
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF20263A),
                    ),
                    decoration: InputDecoration(
                      hintText: "Search leave type...",
                      hintStyle: const TextStyle(
                        color: Color(0xFFA2A7B4),
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF6B7280),
                        size: 18,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(color: Color(0xFFE4E6EC)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(color: Color(0xFFE4E6EC)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide: const BorderSide(
                          color: dashboardBlue,
                          width: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),

                // Tabs / Status Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _statusChip("All"),
                      const SizedBox(width: 8),
                      _statusChip("Pending"),
                      const SizedBox(width: 8),
                      _statusChip("Approved"),
                      const SizedBox(width: 8),
                      _statusChip("Rejected"),
                    ],
                  ),
                ),

                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFE9EAF0)),
                const SizedBox(height: 8),

                Expanded(
                  child: filteredDocs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: dashboardBlue.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.event_busy_rounded,
                                  size: 26,
                                  color: dashboardBlue,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                "No Leaves Found",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111936),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                "Try changing your search or filter",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF7B8192),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                          physics: const BouncingScrollPhysics(),
                          itemCount: filteredDocs.length,
                          itemBuilder: (context, index) {
                            final doc = filteredDocs[index];

                            final Map<String, dynamic> data =
                                doc.data() as Map<String, dynamic>;

                            final String status =
                                data['status']?.toString() ?? "Pending";

                            final String leaveType =
                                data['leaveType']?.toString() ?? "Leave";

                            final String duration =
                                data['leaveDuration']?.toString() ?? "Full Day";

                            final String? halfDaySession =
                                data['halfDaySession']?.toString();

                            final Color statusColor = getStatusColor(status);

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color:
                                    listItemBackgroundColor, // Pure white card
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(
                                    0xFFD8DDE6,
                                  ), // Clearer distinct border
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            LeaveDetailsScreen(data: data),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // TOP ROW
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                color: dashboardBlue
                                                    .withOpacity(0.12),
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                              ),
                                              child: const Icon(
                                                Icons.event_note_rounded,
                                                color: dashboardBlue,
                                                size: 17,
                                              ),
                                            ),

                                            const SizedBox(width: 10),

                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    leaveType,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Color(0xFF111936),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Row(
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .calendar_today_rounded,
                                                        size: 11,
                                                        color: Color(
                                                          0xFF7B8192,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Expanded(
                                                        child: Text(
                                                          getLeaveDateText(doc),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: Color(
                                                                  0xFF7B8192,
                                                                ),
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(width: 6),

                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (status == 'Pending')
                                                  IconButton(
                                                    tooltip: 'Delete Request',
                                                    constraints:
                                                        const BoxConstraints(),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 2,
                                                        ),
                                                    onPressed: () {
                                                      _deletePendingLeaveRequest(
                                                        doc.id,
                                                      );
                                                    },
                                                    icon: const Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      color: Colors.redAccent,
                                                      size: 16,
                                                    ),
                                                  ),
                                                const SizedBox(width: 3),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: statusColor
                                                        .withOpacity(0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          14,
                                                        ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 5,
                                                        height: 5,
                                                        decoration:
                                                            BoxDecoration(
                                                              color:
                                                                  statusColor,
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        status,
                                                        style: TextStyle(
                                                          color: statusColor,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 10),
                                        const Divider(
                                          height: 1,
                                          color: Color(0xFFE2E8F0),
                                        ),
                                        const SizedBox(height: 8),

                                        Row(
                                          children: [
                                            Expanded(
                                              child: _leaveInfo(
                                                icon: Icons.access_time_rounded,
                                                title: "Duration",
                                                value: duration,
                                                color: dashboardBlue,
                                              ),
                                            ),
                                            Expanded(
                                              child: _leaveInfo(
                                                icon: Icons.timelapse_rounded,
                                                title: "Leave Days",
                                                value: formatLeaveDays(
                                                  data['days'],
                                                ),
                                                color: dashboardPurple,
                                              ),
                                            ),
                                            Container(
                                              width: 26,
                                              height: 26,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF8F9FD),
                                                borderRadius:
                                                    BorderRadius.circular(7),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFE2E8F0,
                                                  ),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.arrow_forward_ios_rounded,
                                                size: 11,
                                                color: Color(0xFF7B8192),
                                              ),
                                            ),
                                          ],
                                        ),

                                        if (duration == "Half Day Only" &&
                                            halfDaySession != null) ...[
                                          const SizedBox(height: 8),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: lightBlueAppBar,
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                              border: Border.all(
                                                color: dashboardBlue
                                                    .withOpacity(0.3),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.timelapse_rounded,
                                                  size: 13,
                                                  color: dashboardBlue,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  halfDaySession,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: dashboardBlue,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
