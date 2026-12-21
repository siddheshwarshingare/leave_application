import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:leave_application/services/notification_service.dart';

import '../machine_api/screen/admin/to_admin_seletion_screen.dart';

class ApplyWFHScreen extends StatefulWidget {
  const ApplyWFHScreen({super.key});

  @override
  State<ApplyWFHScreen> createState() => _ApplyWFHScreenState();
}

class _ApplyWFHScreenState extends State<ApplyWFHScreen> {
  final formKey = GlobalKey<FormState>();
  final reasonController = TextEditingController();

  // To / CC recipient state
  final Set<String> selectedToEmails = <String>{};
  final Set<String> selectedCcEmails = <String>{};
  List<Map<String, String>> employees = <Map<String, String>>[];
  List<Map<String, String>> admins = <Map<String, String>>[];
  bool loadingEmployees = false;
  static const int maxCcEmployees = 100;

  // Calendar & WFH Dates State
  final Set<String> selectedWfhDates = <String>{};
  final Set<String> existingWfhDates = <String>{};
  final Map<String, String> holidayNames = <String, String>{};
  List<String> employeeWeeklyOff = <String>[];
  DateTime displayedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool loadingCalendar = false;
  bool loading = false;

  // ==========================================================
  // INIT & DISPOSE
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadCalendarData();
    loadEmployeesAndAdmins();
  }

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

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

  // ==========================================================
  // LOAD EMPLOYEES + ADMINS
  // ==========================================================

  Future<void> loadEmployeesAndAdmins() async {
    try {
      if (mounted) {
        setState(() {
          loadingEmployees = true;
        });
      }

      final User? currentUser = FirebaseAuth.instance.currentUser;

      final QuerySnapshot employeeSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Employee')
          .get();

      final QuerySnapshot adminSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      final List<Map<String, String>> loadedEmployees = [];
      final List<Map<String, String>> loadedAdmins = [];
      final Set<String> addedEmails = {};

      final String currentUserEmail =
          currentUser?.email?.trim().toLowerCase() ?? '';

      for (final QueryDocumentSnapshot doc in employeeSnapshot.docs) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        final String email = data['email']?.toString().trim() ?? '';
        final String name = data['name']?.toString().trim() ?? '';

        if (email.isEmpty || email.toLowerCase() == currentUserEmail) {
          continue;
        }

        final String normalizedEmail = email.toLowerCase();
        if (addedEmails.contains(normalizedEmail)) {
          continue;
        }

        addedEmails.add(normalizedEmail);
        loadedEmployees.add({
          'uid': doc.id,
          'name': name.isEmpty ? email : name,
          'email': email,
          'role': 'Employee',
        });
      }

      for (final QueryDocumentSnapshot doc in adminSnapshot.docs) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        final String email = data['email']?.toString().trim() ?? '';
        final String name = data['name']?.toString().trim() ?? '';

        if (email.isEmpty || email.toLowerCase() == currentUserEmail) {
          continue;
        }

        final String normalizedEmail = email.toLowerCase();
        if (addedEmails.contains(normalizedEmail)) {
          continue;
        }

        addedEmails.add(normalizedEmail);
        loadedEmployees.add({
          'uid': doc.id,
          'name': name.isEmpty ? email : name,
          'email': email,
          'role': 'admin',
        });

        loadedAdmins.add({
          'uid': doc.id,
          'name': name.isEmpty ? email : name,
          'email': email,
          'role': 'admin',
        });
      }

      loadedEmployees.sort(
        (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
      );

      loadedAdmins.sort(
        (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
      );

      if (!mounted) return;

      setState(() {
        employees = loadedEmployees;
        admins = loadedAdmins;
        loadingEmployees = false;
      });
    } catch (e) {
      debugPrint("Failed to load employees/admins: $e");
      if (!mounted) return;
      setState(() {
        loadingEmployees = false;
      });
    }
  }

  // ==========================================================
  // TO ADMIN SELECTOR
  // ==========================================================

  Future<void> _openToAdminSelector() async {
    final Set<String> initialSelection = Set<String>.from(selectedToEmails);

    final Set<String>? result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return ToAdminSelectionDialog(
          admins: admins,
          initialSelection: initialSelection,
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      selectedToEmails
        ..clear()
        ..addAll(result);
    });
  }

  Widget _buildToAdminSelector() {
    final bool hasSelection = selectedToEmails.isNotEmpty;
    String displayText;

    if (!hasSelection) {
      displayText = "Select admins";
    } else if (selectedToEmails.length == 1) {
      final String email = selectedToEmails.first;
      final Map<String, String>? admin = admins
          .cast<Map<String, String>?>()
          .firstWhere((item) => item?['email'] == email, orElse: () => null);
      displayText = admin?['name'] ?? email;
    } else {
      displayText = "${selectedToEmails.length} admins selected";
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: loadingEmployees ? null : _openToAdminSelector,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Color(0xFF102A56),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "To Admins",
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loadingEmployees ? "Loading admins..." : displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: hasSelection
                            ? const Color(0xFF172033)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                    if (hasSelection && selectedToEmails.length == 1) ...[
                      const SizedBox(height: 2),
                      Text(
                        selectedToEmails.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // CC SELECTOR
  // ==========================================================

  Widget buildCcEmployeeSelector() {
    String displayText;

    if (selectedCcEmails.isEmpty) {
      displayText = "Select employees/admins";
    } else if (selectedCcEmails.length == 1) {
      final String email = selectedCcEmails.first;
      final Map<String, String>? employee = employees
          .cast<Map<String, String>?>()
          .firstWhere((item) => item?['email'] == email, orElse: () => null);
      displayText = employee?['name'] ?? email;
    } else {
      displayText = "${selectedCcEmails.length} employees selected";
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: loadingEmployees ? null : openCcEmployeeSelector,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Color(0xFF102A56),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "CC Employees",
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loadingEmployees ? "Loading employees..." : displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selectedCcEmails.isEmpty
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF172033),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> openCcEmployeeSelector() async {
    final Set<String> initialSelection = Set<String>.from(selectedCcEmails);

    final Set<String>? result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return CcEmployeeSelectionDialog(
          employees: employees,
          initialSelection: initialSelection,
          maxSelection: maxCcEmployees,
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      selectedCcEmails
        ..clear()
        ..addAll(result);
    });
  }

  // ==========================================================
  // DATE HELPER FUNCTIONS
  // ==========================================================

  String dateKey(DateTime date) {
    return "${date.year.toString().padLeft(4, '0')}-"
        "${date.month.toString().padLeft(2, '0')}-"
        "${date.day.toString().padLeft(2, '0')}";
  }

  DateTime parseDate(String value) {
    final parts = value.split("-");
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  DateTime? parseHolidayDate(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;

    try {
      final dt = DateFormat('dd-MMM-yyyy').parse(doc.id);
      return DateTime(dt.year, dt.month, dt.day);
    } catch (_) {}

    if (data != null && data['timestamp'] is Timestamp) {
      final dt = (data['timestamp'] as Timestamp).toDate();
      return DateTime(dt.year, dt.month, dt.day);
    }

    if (data != null && data['date'] != null) {
      if (data['date'] is Timestamp) {
        final dt = (data['date'] as Timestamp).toDate();
        return DateTime(dt.year, dt.month, dt.day);
      }
      final text = data['date'].toString().trim();
      try {
        final dt = DateFormat('dd-MMM-yyyy').parse(text);
        return DateTime(dt.year, dt.month, dt.day);
      } catch (_) {}
      try {
        final parts = text.split("-");
        if (parts.length == 3 && parts[0].length == 4) {
          return DateTime(
            int.parse(parts[0]),
            int.parse(parts[1]),
            int.parse(parts[2]),
          );
        }
      } catch (_) {}
    }

    return null;
  }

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

  bool isValidWfhDate(DateTime date) {
    final key = dateKey(date);
    if (existingWfhDates.contains(key)) {
      return false;
    }
    return true;
  }

  // ==========================================================
  // LOAD ALL CALENDAR DATA
  // ==========================================================

  Future<void> loadCalendarData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (mounted) {
      setState(() {
        loadingCalendar = true;
      });
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data()!;
        final dynamic weeklyOffData = userData["weeklyOff"];
        if (weeklyOffData is List) {
          employeeWeeklyOff = weeklyOffData
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }

      final holidaySnapshot = await FirebaseFirestore.instance
          .collection("holidays")
          .get();

      holidayNames.clear();
      for (final doc in holidaySnapshot.docs) {
        final data = doc.data();
        final bool active = data["active"] ?? true;
        if (!active) continue;

        final holidayDate = parseHolidayDate(doc);
        if (holidayDate != null) {
          final key = dateKey(holidayDate);
          holidayNames[key] = data["holiday"]?.toString() ?? "Holiday";
        }
      }

      final wfhSnapshot = await FirebaseFirestore.instance
          .collection("leave_requests")
          .where("uid", isEqualTo: user.uid)
          .get();

      existingWfhDates.clear();
      for (final doc in wfhSnapshot.docs) {
        final data = doc.data();
        final String leaveType =
            data['leaveType']?.toString().trim().toUpperCase() ?? '';
        if (leaveType != 'WFH') continue;
        final String status = data['status']?.toString().toLowerCase() ?? '';
        if (status == 'rejected' || status == 'cancelled') continue;

        final dynamic selectedDatesData = data['selectedDates'];
        if (selectedDatesData is List) {
          for (final item in selectedDatesData) {
            if (item is Timestamp) {
              existingWfhDates.add(dateKey(item.toDate()));
            }
          }
        } else if (data['fromDate'] is Timestamp &&
            data['toDate'] is Timestamp) {
          final DateTime from = (data['fromDate'] as Timestamp).toDate();
          final DateTime to = (data['toDate'] as Timestamp).toDate();
          for (int i = 0; i <= to.difference(from).inDays; i++) {
            existingWfhDates.add(
              dateKey(DateTime(from.year, from.month, from.day + i)),
            );
          }
        }
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint("Failed to load calendar data: $e");
    } finally {
      if (mounted) {
        setState(() {
          loadingCalendar = false;
        });
      }
    }
  }

  // ==========================================================
  // WFH DATE SELECTOR CARD (MAIN SCREEN)
  // ==========================================================

  Widget _buildDateSelectorCard() {
    final bool hasSelection = selectedWfhDates.isNotEmpty;
    final dates = selectedWfhDates.map(parseDate).toList()..sort();

    String displayText;
    if (dates.isEmpty) {
      displayText = "Select WFH dates";
    } else if (dates.length == 1) {
      displayText = _formatDate(dates.first);
    } else {
      displayText =
          "${dates.length} dates (${_formatDate(dates.first)} - ${_formatDate(dates.last)})";
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasSelection
              ? const Color(0xFF102A56)
              : const Color(0xFFE5E7EB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: loading ? null : openWfhCalendarBottomSheet,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFF102A56),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "WFH Dates",
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      loadingCalendar ? "Loading calendar..." : displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: hasSelection
                            ? const Color(0xFF172033)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // WFH CALENDAR BOTTOM SHEET
  // ==========================================================

  Future<void> openWfhCalendarBottomSheet() async {
    final Set<String> tempSelected = Set<String>.from(selectedWfhDates);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // Drag handle bar
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Select WFH Dates",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF172033),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "${tempSelected.length} selected",
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF102A56),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Calendar & Selected dates list in scrollable view
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildBottomSheetCalendar(
                            tempSelected: tempSelected,
                            setModalState: setModalState,
                          ),
                          const SizedBox(height: 14),
                          _buildBottomSheetSelectedDates(
                            tempSelected: tempSelected,
                            setModalState: setModalState,
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // Actions
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              "Cancel",
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF102A56), Color(0xFF173867)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  selectedWfhDates
                                    ..clear()
                                    ..addAll(tempSelected);
                                });
                                Navigator.pop(context);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                "Done",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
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
          },
        );
      },
    );
  }

  Widget _buildBottomSheetCalendar({
    required Set<String> tempSelected,
    required StateSetter setModalState,
  }) {
    final firstDay = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final lastDay = DateTime(displayedMonth.year, displayedMonth.month + 1, 0);
    final startingOffset = firstDay.weekday - 1;
    final totalCells = startingOffset + lastDay.day;
    final rows = (totalCells / 7).ceil();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setModalState(() {
                    displayedMonth = DateTime(
                      displayedMonth.year,
                      displayedMonth.month - 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_left, color: Color(0xFF102A56)),
              ),
              Expanded(
                child: Text(
                  "${_monthName(displayedMonth.month)} ${displayedMonth.year}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF172033),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setModalState(() {
                    displayedMonth = DateTime(
                      displayedMonth.year,
                      displayedMonth.month + 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_right, color: Color(0xFF102A56)),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"].map((
              day,
            ) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF888888),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8),

          Column(
            children: List.generate(rows, (row) {
              return Row(
                children: List.generate(7, (column) {
                  final cellIndex = row * 7 + column;
                  final dayNumber = cellIndex - startingOffset + 1;

                  if (dayNumber < 1 || dayNumber > lastDay.day) {
                    return const Expanded(child: SizedBox(height: 52));
                  }

                  final date = DateTime(
                    displayedMonth.year,
                    displayedMonth.month,
                    dayNumber,
                  );

                  return Expanded(
                    child: _buildBottomSheetDayCell(
                      date: date,
                      tempSelected: tempSelected,
                      setModalState: setModalState,
                    ),
                  );
                }),
              );
            }),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _legendItem(
                color: const Color(0xFF102A56),
                borderColor: const Color(0xFF102A56),
                label: "Selected",
              ),
              _legendItem(
                color: const Color(0xFFE0F2FE),
                borderColor: const Color(0xFFBAE6FD),
                label: "W-Off",
              ),
              _legendItem(
                color: const Color(0xFFFEF3C7),
                borderColor: const Color(0xFFFCD34D),
                label: "Holiday",
              ),
              _legendItem(
                color: const Color(0xFFF1F5F9),
                borderColor: const Color(0xFFE2E8F0),
                label: "Applied",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSheetDayCell({
    required DateTime date,
    required Set<String> tempSelected,
    required StateSetter setModalState,
  }) {
    final key = dateKey(date);
    final valid = isValidWfhDate(date);
    final selected = tempSelected.contains(key);
    final applied = existingWfhDates.contains(key);
    final isWOff = isWeeklyOff(date, employeeWeeklyOff);
    final isHoliday = holidayNames.containsKey(key);

    Color backgroundColor = Colors.transparent;
    Color textColor = const Color(0xFF172033);

    String? subLabel;
    Color subLabelBg = Colors.transparent;
    Color subLabelTextColor = Colors.transparent;

    if (applied) {
      backgroundColor = const Color(0xFFF1F5F9);
      textColor = const Color(0xFF94A3B8);
      subLabel = "Applied";
      subLabelBg = const Color(0xFFE2E8F0);
      subLabelTextColor = const Color(0xFF64748B);
    } else if (selected) {
      backgroundColor = const Color(0xFF102A56);
      textColor = Colors.white;
      subLabel = isHoliday ? (holidayNames[key] ?? "Holiday") : "WFH";
      subLabelBg = Colors.white.withValues(alpha: 0.25);
      subLabelTextColor = Colors.white;
    } else if (isHoliday) {
      backgroundColor = const Color(0xFFFFFBEB);
      textColor = const Color(0xFFB45309);
      subLabel = holidayNames[key] ?? "Holiday";
      subLabelBg = const Color(0xFFFEF3C7);
      subLabelTextColor = const Color(0xFFD97706);
    } else if (isWOff) {
      backgroundColor = const Color(0xFFF0F9FF);
      textColor = const Color(0xFF0369A1);
      subLabel = "W-Off";
      subLabelBg = const Color(0xFFE0F2FE);
      subLabelTextColor = const Color(0xFF0284C7);
    }

    return GestureDetector(
      onTap: valid
          ? () {
              setModalState(() {
                if (tempSelected.contains(key)) {
                  tempSelected.remove(key);
                } else {
                  tempSelected.add(key);
                }
              });
            }
          : null,
      child: Container(
        height: 56,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: selected
              ? Border.all(color: const Color(0xFF102A56), width: 2)
              : isHoliday
              ? Border.all(color: const Color(0xFFFCD34D), width: 1)
              : isWOff
              ? Border.all(color: const Color(0xFFBAE6FD), width: 1)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "${date.day}",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            if (subLabel != null) ...[
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: subLabelBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  subLabel,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: subLabelTextColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSheetSelectedDates({
    required Set<String> tempSelected,
    required StateSetter setModalState,
  }) {
    final dates = tempSelected.map(parseDate).toList()..sort();

    if (dates.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFE5A8)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFFB77900)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                "Select one or more dates on the calendar for Work From Home.",
                style: TextStyle(fontSize: 13, color: Color(0xFF765300)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1FFF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD0F0D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.green),
              const SizedBox(width: 8),
              Text(
                "${dates.length} WFH date${dates.length == 1 ? '' : 's'} selected",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...dates.map((date) {
            final key = dateKey(date);
            final bool isWOff = isWeeklyOff(date, employeeWeeklyOff);
            final bool isHoliday = holidayNames.containsKey(key);

            String tag = "Work Day";
            if (isHoliday) {
              tag = "Holiday: ${holidayNames[key]}";
            } else if (isWOff) {
              tag = "Weekly Off";
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.home_work_outlined,
                    size: 15,
                    color: Color(0xFF102A56),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "${_formatDate(date)} • $tag",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF172033),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setModalState(() {
                        tempSelected.remove(key);
                      });
                    },
                    child: const Icon(Icons.close, size: 18, color: Colors.red),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _legendItem({
    required Color color,
    required Color borderColor,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SUBMIT WFH REQUEST
  // ============================================================

  Future<void> submitWFH() async {
    if (loading || loadingCalendar) {
      return;
    }

    if (selectedToEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one To Admin")),
      );
      return;
    }

    if (!formKey.currentState!.validate()) {
      return;
    }

    if (selectedWfhDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select at least one WFH date on the calendar"),
        ),
      );
      return;
    }

    try {
      setState(() {
        loading = true;
      });

      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("User is not logged in");
      }

      final String uid = currentUser.uid;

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

      final dates = selectedWfhDates.map(parseDate).toList()..sort();
      final DateTime fromDate = dates.first;
      final DateTime toDate = dates.last;
      final double requestedDays = dates.length.toDouble();
      final String formattedDates = dates.map((d) => _formatDate(d)).join(", ");

      final Map<String, dynamic> wfhData = {
        "uid": uid,
        "employeeName": employeeName,
        "employeeEmail": employeeEmail,
        "leaveType": "WFH",
        "leaveDuration": "Full Day",
        "days": requestedDays,
        "fromDate": Timestamp.fromDate(fromDate),
        "toDate": Timestamp.fromDate(toDate),
        "reason": reasonController.text.trim(),
        "emergency": false,
        "halfDaySession": null,
        "status": "Pending",
        "createdAt": FieldValue.serverTimestamp(),
        "toEmails": selectedToEmails.toList(),
        "ccEmails": selectedCcEmails.toList(),
        "selectedDates": dates.map((d) => Timestamp.fromDate(d)).toList(),
      };

      await FirebaseFirestore.instance
          .collection('leave_requests')
          .add(wfhData);

      final List<String> toRecipients = selectedToEmails
          .map((email) => email.trim())
          .where((email) => email.isNotEmpty)
          .toSet()
          .toList();
      final List<String> ccRecipients = selectedCcEmails
          .map((email) => email.trim())
          .where((email) => email.isNotEmpty)
          .toSet()
          .toList();

      if (toRecipients.isNotEmpty || ccRecipients.isNotEmpty) {
        try {
          await emailjs.send(
            'service_90wr32y',
            'template_mga5feh',
            {
              'to_email': toRecipients,
              'cc_email': ccRecipients,
              'request_type': 'WFH',
              'employee_name': employeeName,
              'employee_email': employeeEmail,
              'leave_type': 'WFH',
              'leave_duration': 'Full Day',
              'half_day_session': '-',
              'from_date': _formatDate(fromDate),
              'to_date': _formatDate(toDate),
              'days': _formatLeaveDays(requestedDays),
              'worked_dates': formattedDates,
              'emergency': 'No',
              'reason': reasonController.text.trim(),
              'status': 'Pending',
            },
            emailjs.Options(
              publicKey: '8erlfJzc6WZtfnz0o',
              privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
            ),
          );
        } catch (emailError) {
          debugPrint('WFH email delivery failed: $emailError');
        }
      }

      final selectedAdminUids = admins
          .where(
            (admin) =>
                selectedToEmails.contains(admin['email']) ||
                selectedCcEmails.contains(admin['email']),
          )
          .map((admin) => admin['uid']!)
          .toSet()
          .toList();

      final notificationRef = await FirebaseFirestore.instance
          .collection('notifications')
          .add({
            "createdByUid": currentUser.uid,
            "recipientUids": selectedAdminUids,
            "role": "admin",
            "uid": null,
            "title": "New WFH Request",
            "body": "$employeeName applied for WFH for $formattedDates.",
            "isRead": false,
            "createdAt": FieldValue.serverTimestamp(),
          });
      await NotificationService.sendPushForNotification(notificationRef.id);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("WFH Applied Successfully")));

      Navigator.pop(context);
    } catch (e) {
      debugPrint("Submit WFH error: $e");
      if (!mounted) return;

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
  // FORMATTING HELPERS
  // ============================================================

  String _formatLeaveDays(double days) {
    if (days % 1 == 0) {
      return days.toInt().toString();
    }
    return days.toString();
  }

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

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  // ============================================================
  // WFH SUMMARY UI
  // ============================================================

  Widget _buildWFHSummary() {
    final dates = selectedWfhDates.map(parseDate).toList()..sort();
    final total = dates.length;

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
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.home_work_rounded,
              color: Color(0xFF102A56),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Total WFH Days",
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 3),
                Text(
                  total == 0
                      ? "No dates selected"
                      : "$total day${total == 1 ? '' : 's'}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF102A56),
                  ),
                ),
                if (dates.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    "From ${_formatDate(dates.first)} to ${_formatDate(dates.last)}",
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

  // ============================================================
  // BUILD MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 19,
            color: Colors.white,
          ),
          onPressed: loading ? null : () => Navigator.pop(context),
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
        title: const Text(
          "Apply WFH",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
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
                      color: Colors.black.withValues(alpha: .03),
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
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.home_work_rounded,
                        color: Color(0xFF102A56),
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
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "WFH",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF102A56),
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
              // EMAIL RECIPIENTS (NOT APPROVERS)
              // ========================================================
              sectionLabel("To"),
              _buildToAdminSelector(),
              const SizedBox(height: 14),
              sectionLabel("CC"),
              buildCcEmployeeSelector(),
              if (selectedCcEmails.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 7, left: 4),
                  child: Text(
                    "${selectedCcEmails.length} recipient(s) will receive this WFH email in CC.",
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              const SizedBox(height: 18),

              // ========================================================
              // CALENDAR DATE SELECTION CARD
              // ========================================================
              _sectionLabel("Select Your WFH Dates"),

              _buildDateSelectorCard(),

              const SizedBox(height: 18),

              // ========================================================
              // SUMMARY
              // ========================================================
              if (selectedWfhDates.isNotEmpty) _buildWFHSummary(),

              if (selectedWfhDates.isNotEmpty) const SizedBox(height: 18),

              // ========================================================
              // INFO CARD
              // ========================================================
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF8FAFC), Color(0xFFEFF6FF)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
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
                        color: Color(0xFF102A56),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "WFH Request",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF102A56),
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            "You can select any date on the calendar, including weekly offs and public holidays. To and CC receive email notifications; WFH is auto-approved.",
                            style: TextStyle(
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
              Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF102A56), Color(0xFF173867)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF102A56).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: loading ? null : submitWFH,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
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
                  "Your WFH request has been submitted for approval. To/CC receive an email notification.",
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
}

// ============================================================
// CC EMPLOYEE SELECTION DIALOG (BOTTOM SHEET)
// ============================================================

class CcEmployeeSelectionDialog extends StatefulWidget {
  final List<Map<String, String>> employees;
  final Set<String> initialSelection;
  final int maxSelection;

  const CcEmployeeSelectionDialog({
    super.key,
    required this.employees,
    required this.initialSelection,
    required this.maxSelection,
  });

  @override
  State<CcEmployeeSelectionDialog> createState() =>
      _CcEmployeeSelectionDialogState();
}

class _CcEmployeeSelectionDialogState extends State<CcEmployeeSelectionDialog> {
  late Set<String> selectedEmails;
  final TextEditingController searchController = TextEditingController();
  List<Map<String, String>> filteredEmployees = [];

  @override
  void initState() {
    super.initState();
    selectedEmails = Set<String>.from(widget.initialSelection);
    filteredEmployees = List<Map<String, String>>.from(widget.employees);
    searchController.addListener(_searchEmployees);
  }

  @override
  void dispose() {
    searchController.removeListener(_searchEmployees);
    searchController.dispose();
    super.dispose();
  }

  void _searchEmployees() {
    final String search = searchController.text.trim().toLowerCase();
    if (!mounted) return;

    setState(() {
      if (search.isEmpty) {
        filteredEmployees = List<Map<String, String>>.from(widget.employees);
        return;
      }
      filteredEmployees = widget.employees.where((employee) {
        final String name = employee['name']?.toLowerCase() ?? '';
        final String email = employee['email']?.toLowerCase() ?? '';
        return name.contains(search) || email.contains(search);
      }).toList();
    });
  }

  void _toggleEmployee(String email, bool checked) {
    if (!mounted) return;

    if (checked) {
      if (selectedEmails.contains(email)) return;
      if (selectedEmails.length >= widget.maxSelection) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "You can select maximum ${widget.maxSelection} employees.",
            ),
          ),
        );
        return;
      }
      setState(() {
        selectedEmails.add(email);
      });
    } else {
      setState(() {
        selectedEmails.remove(email);
      });
    }
  }

  void _clearSearch() {
    searchController.clear();
  }

  void _cancel() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop();
  }

  void _done() {
    FocusManager.instance.primaryFocus?.unfocus();
    final Set<String> result = Set<String>.from(selectedEmails);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "Select CC Employees",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "${selectedEmails.length}/${widget.maxSelection}",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF102A56),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: "Search employee name or email",
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.clear_rounded),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF102A56),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  selectedEmails.isEmpty
                      ? "No employees selected"
                      : "${selectedEmails.length} employee(s) selected",
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filteredEmployees.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_search_rounded,
                            size: 45,
                            color: Color(0xFFCBD5E1),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "No employees found",
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: filteredEmployees.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final Map<String, String> employee =
                            filteredEmployees[index];
                        final String name = employee['name'] ?? '';
                        final String email = employee['email'] ?? '';
                        final bool selected = selectedEmails.contains(email);

                        return CheckboxListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 2,
                          ),
                          value: selected,
                          activeColor: const Color(0xFF102A56),
                          checkColor: Colors.white,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          onChanged: (bool? value) {
                            _toggleEmployee(email, value ?? false);
                          },
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _cancel,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF102A56), Color(0xFF173867)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton(
                        onPressed: _done,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "Done",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
