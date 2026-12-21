import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/app_drawer.dart';
import 'admin_bottom_nav.dart';
import 'admin_calendar_screen.dart';
import 'admin_leave_screen.dart';
import 'admin_leave_screen_pend_request.dart';
import 'admin_notification_screen.dart';
import 'wfh_request_screen.dart';

class HRCOffScreen extends StatefulWidget {
  const HRCOffScreen({super.key});

  @override
  State<HRCOffScreen> createState() => _HRCOffScreenState();
}

class _HRCOffScreenState extends State<HRCOffScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ==========================================================
  // FORMAT DATE
  // ==========================================================

  String formatDate(String date) {
    try {
      final parts = date.split('-');

      if (parts.length != 3) {
        return date;
      }

      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);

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

      return "${day.toString().padLeft(2, '0')} "
          "${months[month - 1]} "
          "$year";
    } catch (e) {
      return date;
    }
  }

  // ==========================================================
  // APPROVE C-OFF
  // ==========================================================

  Future<void> approveCOff(String requestId, Map<String, dynamic> data) async {
    if (loading) return;

    final uid = data['uid']?.toString();

    if (uid == null || uid.isEmpty) {
      showMessage("Employee UID is missing.");
      return;
    }

    final employeeName = data['employeeName']?.toString() ?? "Employee";

    final workedDate = data['workedDate']?.toString() ?? "";

    final coffDays = _toDouble(data['coffDays'] ?? 1);

    // ========================================================
    // CONFIRM
    // ========================================================

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Approve C-Off"),
          content: Text(
            "Approve C-Off for $employeeName?\n\n"
            "Worked Date: ${formatDate(workedDate)}\n"
            "C-Off: $coffDays Day",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text("Approve"),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    try {
      setState(() {
        loading = true;
      });

      final hrUser = FirebaseAuth.instance.currentUser;

      if (hrUser == null) {
        throw Exception("HR user is not logged in.");
      }

      // ======================================================
      // REFERENCES
      // ======================================================

      final firestore = FirebaseFirestore.instance;

      final requestRef = firestore.collection('coff_requests').doc(requestId);

      final leaveRef = firestore.collection('toatl_leave').doc(uid);

      // ======================================================
      // TRANSACTION
      // ======================================================

      await firestore.runTransaction((transaction) async {
        // ----------------------------------------------------
        // READ REQUEST
        // ----------------------------------------------------

        final requestSnapshot = await transaction.get(requestRef);

        if (!requestSnapshot.exists) {
          throw Exception("C-Off request no longer exists.");
        }

        final requestData = requestSnapshot.data();

        if (requestData == null) {
          throw Exception("Invalid C-Off request.");
        }

        final currentStatus = requestData['status']?.toString() ?? "";

        // Already processed
        if (currentStatus != "Pending") {
          throw Exception("This request has already been $currentStatus.");
        }

        // ----------------------------------------------------
        // READ LEAVE BALANCE
        // ----------------------------------------------------

        final leaveSnapshot = await transaction.get(leaveRef);

        double currentCoffCl = 0;

        if (leaveSnapshot.exists) {
          final leaveData = leaveSnapshot.data();

          currentCoffCl = _toDouble(leaveData?['coffCl'] ?? 0);
        }

        // ----------------------------------------------------
        // NEW BALANCE
        // ----------------------------------------------------

        final newCoffCl = currentCoffCl + coffDays;

        // ----------------------------------------------------
        // UPDATE REQUEST
        // ----------------------------------------------------

        transaction.update(requestRef, {
          "status": "Approved",
          "approvedAt": FieldValue.serverTimestamp(),
          "approvedBy": hrUser.uid,
        });

        // ----------------------------------------------------
        // UPDATE TOTAL LEAVE
        // ----------------------------------------------------

        if (leaveSnapshot.exists) {
          transaction.update(leaveRef, {"coffCl": newCoffCl.toString()});
        } else {
          transaction.set(leaveRef, {
            "uid": uid,
            "coffCl": newCoffCl.toString(),
            "Sl": "0",
            "Cl": "0",
          }, SetOptions(merge: true));
        }
      });

      // ======================================================
      // EMPLOYEE NOTIFICATION
      // ======================================================

      await firestore.collection('notifications').add({
        "role": "employee",
        "uid": uid,
        "title": "C-Off Approved",
        "body":
            "Your C-Off request for ${formatDate(workedDate)} has been approved.",
        "isRead": false,
        "createdAt": FieldValue.serverTimestamp(),
      });
      // ======================================================
      // APPROVAL EMAIL TO EMPLOYEE
      // ======================================================

      // ======================================================
      // APPROVAL EMAIL TO EMPLOYEE
      // ======================================================

      try {
        final employeeEmail = data['employeeEmail']?.toString().trim() ?? "";

        debugPrint("========================================");
        debugPrint("C-OFF APPROVAL EMAIL");
        debugPrint("Employee Name: $employeeName");
        debugPrint("Employee Email: $employeeEmail");
        debugPrint("========================================");

        if (employeeEmail.isNotEmpty) {
          final response = await emailjs.send(
            "service_90wr32y",
            "template_b04xilb",
            {
              // =================================================
              // RECIPIENT
              // =================================================
              "to_email": employeeEmail,
              // "to_email": 'siddheshwar.shingare@en3.ca',
              //'employee_email': "siddheshwar.shingare@en3.ca",
              // =================================================
              // STATUS FLAGS
              // =================================================
              "approved": true,
              "rejected": false,

              // =================================================
              // REQUEST
              // =================================================
              "request_type": "C-Off",

              // =================================================
              // EMPLOYEE
              // =================================================
              "employee_name": employeeName,
              "employee_email": employeeEmail,
              // "employee_email": "siddheshwar.shingare@en3.ca",

              // =================================================
              // LEAVE
              // =================================================
              "leave_type": "C-Off",
              "leave_duration": "Full Day",
              "half_day_session": "-",

              // =================================================
              // DATES
              // =================================================
              "from_date": formatDate(workedDate),
              "to_date": formatDate(workedDate),

              // =================================================
              // DAYS
              // =================================================
              "days": coffDays.toString(),

              // =================================================
              // C-OFF SPECIFIC
              // =================================================
              "worked_dates": formatDate(workedDate),

              // =================================================
              // OTHER
              // =================================================
              "emergency": "No",
              "reason": data['reason']?.toString() ?? "-",

              // =================================================
              // STATUS
              // =================================================
              "status": "Approved",
              "admin_remarks": "-",
            },
            emailjs.Options(
              publicKey: '8erlfJzc6WZtfnz0o',
              privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
            ),
          );

          debugPrint(
            "C-Off approval email sent: "
            "${response.status} - ${response.text}",
          );
        } else {
          debugPrint("C-Off approval email NOT sent: employee email is empty.");
        }
      } catch (emailError) {
        debugPrint("C-Off approval email failed: $emailError");
      }
      if (!mounted) return;

      showMessage(
        "C-Off approved successfully. $coffDays C-Off added.",
        color: Colors.green,
      );
    } catch (e) {
      if (!mounted) return;

      showMessage(
        e.toString().replaceFirst("Exception: ", ""),
        color: Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ==========================================================
  // REJECT C-OFF
  // ==========================================================

  Future<void> rejectCOff(String requestId, Map<String, dynamic> data) async {
    if (loading) return;

    final employeeName = data['employeeName']?.toString() ?? "Employee";

    final workedDate = data['workedDate']?.toString() ?? "";

    final reasonController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Reject C-Off"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "$employeeName\n"
                "${formatDate(workedDate)}",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: "Rejection reason",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text("Reject"),
            ),
          ],
        );
      },
    );

    final rejectionReason = reasonController.text.trim();

    reasonController.dispose();

    if (result != true) {
      return;
    }

    try {
      setState(() {
        loading = true;
      });

      final hrUser = FirebaseAuth.instance.currentUser;

      if (hrUser == null) {
        throw Exception("HR user is not logged in.");
      }

      final requestRef = FirebaseFirestore.instance
          .collection('coff_requests')
          .doc(requestId);

      // ======================================================
      // TRANSACTION
      // ======================================================

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(requestRef);

        if (!snapshot.exists) {
          throw Exception("C-Off request no longer exists.");
        }

        final requestData = snapshot.data();

        if (requestData == null) {
          throw Exception("Invalid C-Off request.");
        }

        final currentStatus = requestData['status']?.toString() ?? "";

        if (currentStatus != "Pending") {
          throw Exception("This request has already been $currentStatus.");
        }

        transaction.update(requestRef, {
          "status": "Rejected",
          "rejectedAt": FieldValue.serverTimestamp(),
          "rejectedBy": hrUser.uid,
          "rejectionReason": rejectionReason.isEmpty
              ? "Rejected by HR"
              : rejectionReason,
        });
      });

      // ======================================================
      // NOTIFICATION
      // ======================================================

      final uid = data['uid']?.toString();

      if (uid != null && uid.isNotEmpty) {
        await FirebaseFirestore.instance.collection('notifications').add({
          "role": "employee",
          "uid": uid,
          "title": "C-Off Rejected",
          "body":
              "Your C-Off request for ${formatDate(workedDate)} was rejected."
              "${rejectionReason.isEmpty ? "" : " Reason: $rejectionReason"}",
          "isRead": false,
          "createdAt": FieldValue.serverTimestamp(),
        });
      }
      // ======================================================
      // REJECTION EMAIL TO EMPLOYEE
      // ======================================================

      try {
        final employeeEmail = data['employeeEmail']?.toString().trim() ?? "";

        if (employeeEmail.isNotEmpty) {
          await emailjs.send(
            "service_90wr32y",
            "template_b04xilb",
            {
              // "to_email": employeeEmail,
              "to_email": "siddheshwar.shingare@en3.ca",
              // =========================
              // REQUEST
              // =========================
              "request_type": "C-Off",

              // =========================
              // EMPLOYEE
              // =========================
              "employee_name": employeeName,
              "employee_email": employeeEmail,

              // =========================
              // COMMON FIELDS
              // =========================
              "leave_type": "-",
              "leave_duration": "Full Day",
              "half_day_session": "-",

              // =========================
              // DATES
              // =========================
              "from_date": formatDate(workedDate),
              "to_date": formatDate(workedDate),

              // =========================
              // DAYS
              // =========================
              "days": data['coffDays']?.toString() ?? "1",

              // =========================
              // C-OFF SPECIFIC
              // =========================
              "worked_dates": formatDate(workedDate),

              // =========================
              // OTHER
              // =========================
              "emergency": "No",

              "reason": data['reason']?.toString() ?? "-",

              // =========================
              // STATUS
              // =========================
              "status": "Rejected",

              // =========================
              // HR REMARKS
              // =========================
              "admin_remarks": rejectionReason.isEmpty
                  ? "Rejected by HR"
                  : rejectionReason,
            },
            emailjs.Options(
              publicKey: "8erlfJzc6WZtfnz0o",
              privateKey: "wRTOsFZnkQi6yxQX7D-rF",
            ),
          );
        }
      } catch (emailError) {
        debugPrint("C-Off rejection email failed: $emailError");
      }
      if (!mounted) return;

      showMessage("C-Off request rejected.", color: Colors.red);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        e.toString().replaceFirst("Exception: ", ""),
        color: Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ==========================================================
  // DOUBLE CONVERTER
  // ==========================================================

  double _toDouble(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString()) ?? 0;
  }

  // ==========================================================
  // MESSAGE
  // ==========================================================

  void showMessage(String message, {Color color = const Color(0xFF6C2BD9)}) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  // ==========================================================
  // REQUEST CARD
  // ==========================================================

  Widget requestCard(String requestId, Map<String, dynamic> data) {
    final employeeName = data['employeeName']?.toString() ?? "Unknown Employee";

    final employeeEmail = data['employeeEmail']?.toString() ?? "";

    final workedDate = data['workedDate']?.toString() ?? "";

    final dayType = data['dayType']?.toString() ?? "Weekly Off";

    final reason = data['reason']?.toString() ?? "";

    final status = data['status']?.toString() ?? "Pending";

    final coffDays = _toDouble(data['coffDays'] ?? 1);

    Color statusColor;

    if (status == "Approved") {
      statusColor = Colors.green;
    } else if (status == "Rejected") {
      statusColor = Colors.red;
    } else {
      statusColor = Colors.orange;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2D9F3), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ====================================================
          // EMPLOYEE
          // ====================================================
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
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

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employeeName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF17133A),
                      ),
                    ),

                    if (employeeEmail.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          employeeEmail,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF8A8FA3),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor == Colors.green
                      ? const Color(0xFFDCFCE7)
                      : statusColor == Colors.red
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: statusColor == Colors.green
                        ? const Color(0xFF15803D)
                        : statusColor == Colors.red
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ====================================================
          // DATE
          // ====================================================
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F7FC),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Worked Date",
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF8A8FA3),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatDate(workedDate),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      "C-Off",
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF8A8FA3),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "$coffDays Day",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6D28D9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ====================================================
          // DAY TYPE
          // ====================================================
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              dayType,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF16A34A),
              ),
            ),
          ),

          // ====================================================
          // REASON
          // ====================================================
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Reason",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF8A8FA3),
                    ),
                  ),
                  const SizedBox(height: 2),
                  _ExpandableReasonText(reason: reason),
                ],
              ),
            ),
          ],

          // ====================================================
          // ACTIONS
          // ====================================================
          if (status == "Pending") ...[
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: loading
                        ? null
                        : () {
                            rejectCOff(requestId, data);
                          },
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text(
                      "Reject",
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: loading
                        ? null
                        : () {
                            approveCOff(requestId, data);
                          },
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text(
                      "Approve",
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // STATUS TAB LIST
  // ==========================================================

  Widget _buildStatusList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    String status,
  ) {
    final filteredDocs = docs.where((doc) {
      final requestStatus = doc.data()['status']?.toString() ?? 'Pending';
      return requestStatus.toLowerCase() == status.toLowerCase();
    }).toList();

    if (filteredDocs.isEmpty) {
      final message = status == 'Pending'
          ? 'No pending requests'
          : status == 'Approved'
          ? 'No approved requests'
          : 'No rejected requests';

      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              status == 'Pending'
                  ? Icons.pending_actions_rounded
                  : status == 'Approved'
                  ? Icons.check_circle_outline_rounded
                  : Icons.cancel_outlined,
              size: 54,
              color: const Color(0xFFBDBDBD),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF777777),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 25),
      itemCount: filteredDocs.length,
      itemBuilder: (context, index) {
        final doc = filteredDocs[index];
        return requestCard(doc.id, doc.data());
      },
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    Color activeTabColor;
    if (_tabController.index == 0) {
      activeTabColor = const Color(0xFFD97706); // Pending
    } else if (_tabController.index == 1) {
      activeTabColor = const Color(0xFF15803D); // Approved
    } else {
      activeTabColor = const Color(0xFFDC2626); // Rejected
    }

    return Scaffold(
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 2),
      backgroundColor: const Color(0xFFF7F7FB),
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,

        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF102A56), Color(0xFF173867)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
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

                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: Color(0xFFFFFFFF),
                          size: 25,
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
        title: const Text(
          "C-Off Requests",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Container(
            color: Colors.white,
            alignment: Alignment.center,
            child: TabBar(
              controller: _tabController,
              indicatorColor: activeTabColor,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: activeTabColor,
              unselectedLabelColor: const Color(0xFF888888),
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Pending'),
                Tab(text: 'Approved'),
                Tab(text: 'Rejected'),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('coff_requests')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF6C2BD9)),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    "Unable to load C-Off requests.\n\n${snapshot.error}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            return TabBarView(
              controller: _tabController,
              children: [
                _buildStatusList(docs, 'Pending'),
                _buildStatusList(docs, 'Approved'),
                _buildStatusList(docs, 'Rejected'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExpandableReasonText extends StatefulWidget {
  final String reason;
  const _ExpandableReasonText({required this.reason});

  @override
  State<_ExpandableReasonText> createState() => _ExpandableReasonTextState();
}

class _ExpandableReasonTextState extends State<_ExpandableReasonText> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final String text = widget.reason.trim();
    if (text.isEmpty) {
      return const Text(
        "-",
        style: TextStyle(
          color: Color(0xFF374151),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final bool isLong = text.length > 50;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: isExpanded ? null : 2,
          overflow: isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF374151),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (isLong)
          InkWell(
            onTap: () {
              setState(() {
                isExpanded = !isExpanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isExpanded ? "Show Less" : "Read More",
                    style: const TextStyle(
                      color: Color(0xFF6D28D9),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 14,
                    color: Color(0xFF6D28D9),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
