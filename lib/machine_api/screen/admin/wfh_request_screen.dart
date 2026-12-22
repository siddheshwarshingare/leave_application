import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'admin_bottom_nav.dart';

class WFHRequestsScreen extends StatefulWidget {
  const WFHRequestsScreen({super.key});

  @override
  State<WFHRequestsScreen> createState() => _WFHRequestsScreenState();
}

class _WFHRequestsScreenState extends State<WFHRequestsScreen> {
  int selectedTab = 0;

  static const Color primary = Color(0xFF7542E8);
  static const Color background = Color(0xFFF5F5FA);
  static const Color darkText = Color(0xFF30303A);
  static const Color greyText = Color(0xFF92929B);
  static const Color green = Color(0xFF49B35A);
  static const Color red = Color(0xFFFF4545);
  static const Color orange = Color(0xFFFF941F);

  final List<String> tabs = ['Pending', 'Approved', 'Rejected'];

  // --------------------------------------------------
  // UPDATE WFH STATUS
  // --------------------------------------------------

  Future<void> _setStatus(
    BuildContext context,
    String id,
    String status,
  ) async {
    try {
      final ref = FirebaseFirestore.instance
          .collection('leave_requests')
          .doc(id);

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);

        if (!snap.exists || snap.data()?['status'] != 'Pending') {
          throw Exception('Only pending WFH requests can be updated');
        }

        if ((snap.data()?['leaveType'] ?? '').toString().toUpperCase() !=
            'WFH') {
          throw Exception('Not a WFH request');
        }

        tx.update(ref, {
          'status': status,
          if (status == 'Approved') 'approvedAt': FieldValue.serverTimestamp(),
          if (status == 'Rejected') 'rejectedAt': FieldValue.serverTimestamp(),
        });
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('WFH request $status successfully'),
            backgroundColor: status == 'Approved' ? green : red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // --------------------------------------------------
  // HELPERS
  // --------------------------------------------------

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    return '${date.day.toString().padLeft(2, '0')} '
        '${_month(date.month)} ${date.year}';
  }

  String _month(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return green;
      case 'rejected':
        return red;
      default:
        return orange;
    }
  }

  // --------------------------------------------------
  // STATUS TABS
  // --------------------------------------------------

  Widget _buildTabs() {
    return Container(
      color: Colors.white,
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = selectedTab == index;

          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  selectedTab = index;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? primary : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Center(
                  child: Text(
                    tabs[index],
                    style: TextStyle(
                      color: selected ? primary : greyText,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --------------------------------------------------
  // STATUS BADGE
  // --------------------------------------------------

  Widget _statusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // EMPLOYEE HEADER
  // --------------------------------------------------

  Widget _employeeHeader(Map<String, dynamic> data, String status) {
    return Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFF2EEFF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: primary,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (data['employeeName'] ?? 'Employee').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: darkText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (data['employeeEmail'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: greyText, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        _statusBadge(status),
      ],
    );
  }

  // --------------------------------------------------
  // DATE AND DAYS SECTION
  // --------------------------------------------------

  Widget _dateSection(DateTime? from, DateTime? to, dynamic days) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7FB),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EBFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WFH Date',
                  style: TextStyle(color: greyText, fontSize: 10),
                ),
                const SizedBox(height: 5),
                Text(
                  from == null
                      ? '-'
                      : _formatDate(from) +
                            (to != null && from != to
                                ? ' - ${_formatDate(to)}'
                                : ''),
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Duration',
                style: TextStyle(color: greyText, fontSize: 10),
              ),
              const SizedBox(height: 5),
              Text(
                '${days ?? '-'} Days',
                style: const TextStyle(
                  color: primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // REASON WITH READ MORE / LESS
  // --------------------------------------------------

  Widget _reasonSection(String reason) {
    return _ExpandableReason(reason: reason);
  }

  // --------------------------------------------------
  // APPROVE / REJECT BUTTONS
  // --------------------------------------------------

  Widget _actionButtons(BuildContext context, String id) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () => _confirmAction(context, id, 'Rejected'),
              icon: const Icon(Icons.close, size: 17),
              label: const Text('Reject'),
              style: OutlinedButton.styleFrom(
                foregroundColor: red,
                side: const BorderSide(color: red),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              onPressed: () => _confirmAction(context, id, 'Approved'),
              icon: const Icon(Icons.check, size: 17),
              label: const Text('Approve'),
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // CONFIRMATION
  // --------------------------------------------------

  Future<void> _confirmAction(
    BuildContext context,
    String id,
    String status,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$status WFH Request?'),
        content: Text(
          'Are you sure you want to ${status.toLowerCase()} this request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: status == 'Approved' ? green : red,
              foregroundColor: Colors.white,
            ),
            child: Text(status),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await _setStatus(context, id, status);
    }
  }

  // --------------------------------------------------
  // REQUEST CARD
  // --------------------------------------------------

  Widget _requestCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final status = (data['status'] ?? 'Pending').toString();
    final from = _date(data['fromDate']);
    final to = _date(data['toDate']);
    final reason = (data['reason'] ?? '-').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE8E8EF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _employeeHeader(data, status),

          const SizedBox(height: 16),

          _dateSection(from, to, data['days']),

          const SizedBox(height: 14),

          const Text(
            'Reason',
            style: TextStyle(
              color: greyText,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          _reasonSection(reason),

          if (status.toLowerCase() == 'pending') ...[
            const SizedBox(height: 16),
            _actionButtons(context, doc.id),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _emptyState() {
    final messages = [
      'No pending WFH requests',
      'No approved WFH requests',
      'No rejected WFH requests',
    ];

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 75,
            width: 75,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EBFF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.home_work_outlined,
              size: 35,
              color: primary,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            messages[selectedTab],
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Requests will appear here.',
            style: TextStyle(color: greyText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AdminBottomNavBar(
        currentIndex: 3,
        weekOffLabel: 'WFH',
      ),
      backgroundColor: background,
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   surfaceTintColor: Colors.white,
      //
      //   centerTitle: true,
      //
      //   automaticallyImplyLeading: true,
      //   flexibleSpace: Container(
      //     decoration: const BoxDecoration(
      //       gradient: LinearGradient(
      //         colors: [Color(0xFF102A56), Color(0xFF173867)],
      //         begin: Alignment.topLeft,
      //         end: Alignment.bottomRight,
      //       ),
      //     ),
      //   ),
      //
      //   title: const Text(
      //     'WFH Requests',
      //     style: TextStyle(
      //       color: Colors.white,
      //       fontSize: 18,
      //       fontWeight: FontWeight.w700,
      //     ),
      //   ),
      // ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.white,

        iconTheme: const IconThemeData(
          color: Colors.white, // Back arrow color
          size: 24,
        ),

        centerTitle: true,
        automaticallyImplyLeading: true,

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
          'WFH Requests',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildTabs(),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('leave_requests')
                  .where('leaveType', isEqualTo: 'WFH')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }

                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }

                final docs = [...snap.data!.docs];

                docs.sort((a, b) {
                  final av = a.data()['createdAt'];
                  final bv = b.data()['createdAt'];

                  final ad = av is Timestamp
                      ? av.toDate()
                      : DateTime.fromMillisecondsSinceEpoch(0);

                  final bd = bv is Timestamp
                      ? bv.toDate()
                      : DateTime.fromMillisecondsSinceEpoch(0);

                  return bd.compareTo(ad);
                });

                final selectedStatus = tabs[selectedTab].toLowerCase();

                final filteredDocs = docs.where((doc) {
                  final status = (doc.data()['status'] ?? 'Pending')
                      .toString()
                      .toLowerCase();

                  return status == selectedStatus;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return _emptyState();
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    return _requestCard(context, filteredDocs[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// EXPANDABLE REASON WIDGET
// --------------------------------------------------

class _ExpandableReason extends StatefulWidget {
  final String reason;

  const _ExpandableReason({required this.reason});

  @override
  State<_ExpandableReason> createState() => _ExpandableReasonState();
}

class _ExpandableReasonState extends State<_ExpandableReason> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: Color(0xFF666670),
      fontSize: 13,
      height: 1.45,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.reason,
          maxLines: expanded ? null : 3,
          overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: textStyle,
        ),
        if (widget.reason.length > 100)
          GestureDetector(
            onTap: () {
              setState(() {
                expanded = !expanded;
              });
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                expanded ? 'Read Less' : 'Read More',
                style: const TextStyle(
                  color: Color(0xFF7542E8),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class ApplyWFHScreen extends StatefulWidget {
  const ApplyWFHScreen({super.key});

  @override
  State<ApplyWFHScreen> createState() => _ApplyWFHScreenState();
}

class _ApplyWFHScreenState extends State<ApplyWFHScreen> {
  final formKey = GlobalKey<FormState>();
  final reasonController = TextEditingController();
  // ==========================================================
  // INIT
  // ==========================================================
  // ==========================================================
  // LOAD EMPLOYEES + ADMINS
  // ==========================================================

  // ==========================================================
  // SECTION LABEL
  // ==========================================================

  Widget sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF777777),
        ),
      ),
    );
  }

  // ============================================================
  // STATE
  // ============================================================

  DateTime? fromDate;
  DateTime? toDate;
  double totalDays = 0;

  /// Employee-specific weekly offs.
  /// Example:
  /// ["Saturday", "Sunday"]
  List<String> employeeWeeklyOff = [];

  bool loading = false;

  /// WFH is fixed. No dropdown is required.
  final String requestType = "WFH";

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    // Employees can select their own WFH dates; no admin assignment is needed.
    loadEmployeeWeeklyOff();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD EMPLOYEE WEEKLY OFF
  // ============================================================

  Future<void> loadEmployeeWeeklyOff() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return;
      }

      final DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        return;
      }

      final Map<String, dynamic>? data =
          userDoc.data() as Map<String, dynamic>?;

      if (data == null) {
        return;
      }

      final dynamic weeklyOffData = data['weeklyOff'];

      List<String> weeklyOff = [];

      if (weeklyOffData is List) {
        weeklyOff = weeklyOffData
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }

      debugPrint("EMPLOYEE WEEKLY OFF = $weeklyOff");

      if (!mounted) {
        return;
      }

      setState(() {
        employeeWeeklyOff = weeklyOff;
      });

      calculateTotalDays();
    } catch (e) {
      debugPrint("Failed to load weekly off: $e");
    }
  }

  // ============================================================
  // CHECK WEEKLY OFF
  // ============================================================

  bool isWeeklyOff(DateTime date, List<String> weeklyOff) {
    const List<String> dayNames = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
    ];

    final String dayName = dayNames[date.weekday - 1];

    return weeklyOff.contains(dayName);
  }

  // ============================================================
  // CALCULATE WORKING DAYS
  // ============================================================

  int calculateWorkingDays(DateTime from, DateTime to, List<String> weeklyOff) {
    // WFH can be applied on any calendar day, including weekly offs/holidays.
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    return end.difference(start).inDays + 1;
  }

  // ============================================================
  // CALCULATE TOTAL WFH DAYS
  // ============================================================

  double calculateWFHDays(DateTime from, DateTime to, List<String> weeklyOff) {
    final int workingDays = calculateWorkingDays(from, to, weeklyOff);

    return workingDays.toDouble();
  }

  // ============================================================
  // CALCULATE TOTAL DAYS FOR UI
  // ============================================================

  void calculateTotalDays() {
    if (fromDate == null || toDate == null) {
      if (mounted) {
        setState(() {
          totalDays = 0;
        });
      }

      return;
    }

    final double calculatedDays = calculateWFHDays(
      fromDate!,
      toDate!,
      employeeWeeklyOff,
    );

    if (mounted) {
      setState(() {
        totalDays = calculatedDays;
      });
    }
  }

  // ============================================================
  // DUPLICATE / OVERLAPPING WFH CHECK
  // ============================================================

  Future<bool> hasDuplicateWFH(String uid, DateTime from, DateTime to) async {
    final QuerySnapshot snap = await FirebaseFirestore.instance
        .collection('leave_requests')
        .where('uid', isEqualTo: uid)
        .get();

    final DateTime selectedFrom = DateTime(from.year, from.month, from.day);

    final DateTime selectedTo = DateTime(to.year, to.month, to.day);

    for (final doc in snap.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Only check WFH requests.
      final String leaveType =
          data['leaveType']?.toString().trim().toUpperCase() ?? '';

      if (leaveType != 'WFH') {
        continue;
      }

      final String status = data['status']?.toString().toLowerCase() ?? '';

      // Rejected/cancelled requests don't block dates.
      if (status == 'rejected' || status == 'cancelled') {
        continue;
      }

      if (data['fromDate'] == null || data['toDate'] == null) {
        continue;
      }

      final dynamic fromValue = data['fromDate'];
      final dynamic toValue = data['toDate'];

      if (fromValue is! Timestamp || toValue is! Timestamp) {
        continue;
      }

      final DateTime existingFromRaw = fromValue.toDate();
      final DateTime existingToRaw = toValue.toDate();

      final DateTime existingFrom = DateTime(
        existingFromRaw.year,
        existingFromRaw.month,
        existingFromRaw.day,
      );

      final DateTime existingTo = DateTime(
        existingToRaw.year,
        existingToRaw.month,
        existingToRaw.day,
      );

      final bool overlap =
          !(selectedTo.isBefore(existingFrom) ||
              selectedFrom.isAfter(existingTo));

      if (overlap) {
        return true;
      }
    }

    return false;
  }

  // ============================================================
  // PICK FROM DATE
  // ============================================================

  Future<void> pickFromDate() async {
    if (loading) {
      return;
    }

    final DateTime today = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(2030),
      initialDate: fromDate ?? today,
    );

    if (picked == null) {
      return;
    }

    setState(() {
      fromDate = DateTime(picked.year, picked.month, picked.day);

      if (toDate != null && toDate!.isBefore(fromDate!)) {
        toDate = null;
      }
    });

    calculateTotalDays();
  }

  // ============================================================
  // PICK TO DATE
  // ============================================================

  Future<void> pickToDate() async {
    if (loading) {
      return;
    }

    final DateTime today = DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      firstDate: fromDate ?? today,
      lastDate: DateTime(2030),
      initialDate: toDate ?? fromDate ?? today,
    );

    if (picked == null) {
      return;
    }

    setState(() {
      toDate = DateTime(picked.year, picked.month, picked.day);
    });

    calculateTotalDays();
  }

  // ============================================================
  // SUBMIT WFH
  // ============================================================

  Future<void> submitWFH() async {
    if (loading) {
      return;
    }

    // ==========================================================
    // FORM VALIDATION
    // ==========================================================

    if (!formKey.currentState!.validate()) {
      return;
    }

    // ==========================================================
    // DATE VALIDATION
    // ==========================================================

    if (fromDate == null || toDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select WFH From Date and To Date"),
        ),
      );
      return;
    }

    if (toDate!.isBefore(fromDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("To Date cannot be before From Date")),
      );

      return;
    }
    // if (selectedToEmail == null || selectedToEmail!.trim().isEmpty) {
    //   ScaffoldMessenger.of(
    //     context,
    //   ).showSnackBar(const SnackBar(content: Text("Please select a To Admin")));

    //   return;
    // }

    try {
      setState(() {
        loading = true;
      });

      // ==========================================================
      // CURRENT USER
      // ==========================================================

      final User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw Exception("User is not logged in");
      }

      final String uid = currentUser.uid;
      // ==========================================================
      // FETCH EMPLOYEE DATA
      // ==========================================================

      final DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        throw Exception("Employee data not found");
      }

      final Map<String, dynamic> userData =
          userDoc.data() as Map<String, dynamic>;

      final String employeeName = userData['name']?.toString() ?? "";

      final String employeeEmail =
          userData['email']?.toString() ?? currentUser.email ?? "";

      // ==========================================================
      // GET WEEKLY OFF FROM FIREBASE
      // ==========================================================

      final dynamic weeklyOffData = userData['weeklyOff'];

      final List<String> weeklyOff = weeklyOffData is List
          ? weeklyOffData
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList()
          : <String>[];

      debugPrint("EMPLOYEE WEEKLY OFF = $weeklyOff");

      if (mounted) {
        setState(() {
          employeeWeeklyOff = weeklyOff;
        });
      }

      // ==========================================================
      // DUPLICATE WFH CHECK
      // ==========================================================

      final bool duplicate = await hasDuplicateWFH(uid, fromDate!, toDate!);

      if (duplicate) {
        if (!mounted) {
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("WFH already applied for these dates")),
        );

        return;
      }

      // ==========================================================
      // CALCULATE WORKING DAYS
      // ==========================================================

      final int workingDays = calculateWorkingDays(
        fromDate!,
        toDate!,
        weeklyOff,
      );

      debugPrint("WFH WORKING DAYS = $workingDays");

      // ==========================================================
      // FINAL WFH DAYS
      // ==========================================================

      final double requestedDays = workingDays.toDouble();

      debugPrint("FINAL WFH DAYS = $requestedDays");

      // ==========================================================
      // SAVE WFH REQUEST
      // ==========================================================

      final Map<String, dynamic> wfhData = {
        "uid": uid,

        "employeeName": employeeName,

        "employeeEmail": employeeEmail,

        "leaveType": "WFH",

        "leaveDuration": "Full Day",

        "days": requestedDays,

        "fromDate": Timestamp.fromDate(fromDate!),

        "toDate": Timestamp.fromDate(toDate!),

        "reason": reasonController.text.trim(),

        "emergency": false,

        "halfDaySession": null,

        "status": "Approved",
        "approvedAt": FieldValue.serverTimestamp(),
        "createdAt": FieldValue.serverTimestamp(),
        "selectedDates": List.generate(
          toDate!.difference(fromDate!).inDays + 1,
          (index) => Timestamp.fromDate(
            DateTime(fromDate!.year, fromDate!.month, fromDate!.day + index),
          ),
        ),
      };

      await FirebaseFirestore.instance
          .collection('leave_requests')
          .add(wfhData);

      // ==========================================================
      // ADMIN NOTIFICATION
      // ==========================================================

      await FirebaseFirestore.instance.collection('notifications').add({
        "role": "admin",

        "uid": null,

        "title": "WFH Auto-Approved",

        "body":
            "$employeeName applied for WFH. "
            "Automatically approved (${_formatLeaveDays(requestedDays)} day(s)).",

        "isRead": false,

        "createdAt": FieldValue.serverTimestamp(),
      });

      // ==========================================================
      // SUCCESS
      // ==========================================================

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("WFH Applied Successfully")));

      Navigator.pop(context);
    } catch (e) {
      debugPrint("Submit WFH error: $e");

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst("Exception: ", ""))),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ============================================================
  // FORMAT DAYS
  // ============================================================

  String _formatLeaveDays(double days) {
    if (days % 1 == 0) {
      return days.toInt().toString();
    }

    return days.toString();
  }

  // ============================================================
  // SECTION LABEL
  // ============================================================

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 3, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Color(0xFF172033),
        ),
      ),
    );
  }

  // ============================================================
  // DATE CARD
  // ============================================================

  Widget _dateCard({
    required String title,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool selected = date != null;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? const Color(0xFFC4B5FD) : const Color(0xFFE5E7EB),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E9FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: const Color(0xFF6D28D9)),
                ),

                const Spacer(),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),

            const SizedBox(height: 4),

            Text(
              selected
                  ? "${date.day.toString().padLeft(2, '0')} "
                        "${_monthName(date.month)} "
                        "${date.year}"
                  : "Select date",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFF172033)
                    : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MONTH NAME
  // ============================================================

  String _monthName(int month) {
    const List<String> months = [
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

    return months[month - 1];
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),

      appBar: AppBar(
        title: const Text(
          "Apply WFH",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),

      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Form(
          key: formKey,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              // ========================================================
              // REQUEST TYPE
              // ========================================================
              _sectionLabel("Request Type"),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0E9FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.home_work_rounded,
                        color: Color(0xFF6D28D9),
                      ),
                    ),

                    const SizedBox(width: 12),

                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Work From Home",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF172033),
                            ),
                          ),

                          SizedBox(height: 3),

                          Text(
                            "Apply for working remotely",
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "WFH",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6D28D9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ========================================================
              // REASON
              // ========================================================
              _sectionLabel("Reason"),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: TextFormField(
                  controller: reasonController,

                  maxLines: 4,

                  enabled: !loading,

                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF172033),
                  ),

                  decoration: const InputDecoration(
                    hintText: "Tell us why you want to work from home...",

                    hintStyle: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 13,
                    ),

                    prefixIcon: Padding(
                      padding: EdgeInsets.only(left: 14, right: 8, top: 14),
                      child: Icon(
                        Icons.notes_rounded,
                        color: Color(0xFF6D28D9),
                      ),
                    ),

                    prefixIconConstraints: BoxConstraints(
                      minWidth: 45,
                      minHeight: 45,
                    ),

                    border: InputBorder.none,

                    contentPadding: EdgeInsets.all(16),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Enter reason";
                    }

                    if (value.trim().length < 10) {
                      return "Reason too short";
                    }

                    return null;
                  },
                ),
              ),

              const SizedBox(height: 18),

              // ========================================================
              // DATES
              // ========================================================
              _sectionLabel("Select Your WFH Dates"),

              Row(
                children: [
                  Expanded(
                    child: _dateCard(
                      title: "From Date",
                      date: fromDate,
                      icon: Icons.calendar_today_rounded,
                      onTap: pickFromDate,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _dateCard(
                      title: "To Date",
                      date: toDate,
                      icon: Icons.event_rounded,
                      onTap: pickToDate,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // ========================================================
              // SUMMARY
              // ========================================================
              if (fromDate != null && toDate != null) _buildWFHSummary(),

              if (fromDate != null && toDate != null)
                const SizedBox(height: 18),

              // ========================================================
              // INFO
              // ========================================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFDDD6FE)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF6D28D9),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "WFH Request",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF312E81),
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            "You can apply for any date, including weekly offs and public holidays. No admin assignment or approval is required.",
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ========================================================
              // SUBMIT BUTTON
              // ========================================================
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: loading ? null : submitWFH,

                  style: ElevatedButton.styleFrom(
                    elevation: 0,

                    backgroundColor: const Color(0xFF6D28D9),

                    disabledBackgroundColor: const Color(0xFFB8A5E8),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),

                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),

                    child: loading
                        ? const SizedBox(
                            key: ValueKey("loading"),
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Row(
                            key: ValueKey("submit"),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 19,
                              ),

                              SizedBox(width: 9),

                              Text(
                                "Submit WFH Request",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              const Center(
                child: Text(
                  "Your WFH request will be automatically approved",
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // WFH SUMMARY UI
  // ============================================================

  Widget _buildWFHSummary() {
    final int workingDays = calculateWorkingDays(
      fromDate!,
      toDate!,
      employeeWeeklyOff,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF0E9FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.home_work_rounded,
              color: Color(0xFF6D28D9),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Total WFH",
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),

                const SizedBox(height: 3),

                Text(
                  totalDays == 0
                      ? "No working days"
                      : "${_formatLeaveDays(totalDays)} "
                            "day${totalDays == 1 ? '' : 's'}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF312E81),
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  "$workingDays working day${workingDays == 1 ? '' : 's'} in selected range",
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF6B7280),
                  ),
                ),

                if (employeeWeeklyOff.isNotEmpty) ...[
                  const SizedBox(height: 3),

                  Text(
                    "Weekly off: ${employeeWeeklyOff.join(', ')}",
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
