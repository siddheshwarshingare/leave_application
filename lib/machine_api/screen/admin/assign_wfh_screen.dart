import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AssignWFHScreen extends StatefulWidget {
  const AssignWFHScreen({super.key});

  @override
  State<AssignWFHScreen> createState() => _AssignWFHScreenState();
}

class _AssignWFHScreenState extends State<AssignWFHScreen> {
  String? selectedUid;
  DateTime? fromDate;
  DateTime? toDate;

  bool saving = false;

  static const Color primary = Color(0xFF7542E8);
  static const Color background = Color(0xFFF5F5FA);
  static const Color darkText = Color(0xFF30303A);
  static const Color greyText = Color(0xFF92929B);
  static const Color green = Color(0xFF49B35A);

  // --------------------------------------------------
  // DATE HELPERS
  // --------------------------------------------------

  String formatDate(DateTime? date) {
    if (date == null) return 'Select date';

    return '${date.day.toString().padLeft(2, '0')} '
        '${monthName(date.month)} ${date.year}';
  }

  String monthName(int month) {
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

  int get totalDays {
    if (fromDate == null || toDate == null) return 0;

    return toDate!.difference(fromDate!).inDays + 1;
  }

  // --------------------------------------------------
  // PICK DATE
  // --------------------------------------------------

  Future<void> pickDate(bool isFrom) async {
    final today = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(2035),
      initialDate: (isFrom ? fromDate : toDate) ?? fromDate ?? today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primary,
              onPrimary: Colors.white,
              surface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    setState(() {
      if (isFrom) {
        fromDate = DateTime(picked.year, picked.month, picked.day);

        if (toDate != null && toDate!.isBefore(fromDate!)) {
          toDate = null;
        }
      } else {
        toDate = DateTime(picked.year, picked.month, picked.day);
      }
    });
  }

  // --------------------------------------------------
  // SAVE ASSIGNMENT
  // --------------------------------------------------

  Future<void> saveAssignment() async {
    if (selectedUid == null || fromDate == null || toDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select employee and both dates')),
      );
      return;
    }

    if (toDate!.isBefore(fromDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('To date cannot be before From date')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(selectedUid)
          .get();

      if (!userDoc.exists) {
        throw Exception('Employee not found');
      }

      final user = userDoc.data()!;

      await FirebaseFirestore.instance.collection('wfh_assignments').add({
        'uid': selectedUid,
        'fromDate': Timestamp.fromDate(fromDate!),
        'toDate': Timestamp.fromDate(toDate!),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'WFH dates assigned to '
            '${user['name'] ?? user['email'] ?? 'employee'}',
          ),
          backgroundColor: green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      setState(() {
        selectedUid = null;
        fromDate = null;
        toDate = null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Assignment failed: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  // --------------------------------------------------
  // SECTION TITLE
  // --------------------------------------------------

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 19, color: primary),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // DATE CARD
  // --------------------------------------------------

  Widget dateCard({
    required String title,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: saving ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F7FC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: date == null
                  ? const Color(0xFFE7E4EF)
                  : primary.withOpacity(0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: primary, size: 17),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      color: greyText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                date == null
                    ? 'Select date'
                    : '${date.day.toString().padLeft(2, '0')} '
                          '${monthName(date.month)}',
                style: TextStyle(
                  color: date == null ? greyText : darkText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (date != null) ...[
                const SizedBox(height: 3),
                Text(
                  date.year.toString(),
                  style: const TextStyle(color: greyText, fontSize: 11),
                ),
              ],
              const SizedBox(height: 9),
              const Row(
                children: [
                  Icon(Icons.edit_calendar_outlined, color: primary, size: 13),
                  SizedBox(width: 4),
                  Text(
                    'Change date',
                    style: TextStyle(
                      color: primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SELECTED DATE SUMMARY
  // --------------------------------------------------

  Widget dateSummary() {
    if (fromDate == null || toDate == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EDFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.home_work_outlined,
              color: primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selected WFH Period',
                  style: TextStyle(
                    color: greyText,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${formatDate(fromDate)} - ${formatDate(toDate)}',
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                '$totalDays',
                style: const TextStyle(
                  color: primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'Days',
                style: TextStyle(
                  color: primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // EMPLOYEE DROPDOWN
  // --------------------------------------------------

  Widget employeeDropdown() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Employee')
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text('Unable to load employees: ${snap.error}');
        }

        if (!snap.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(15),
              child: CircularProgressIndicator(color: primary),
            ),
          );
        }

        final docs = snap.data!.docs;

        return DropdownButtonFormField<String>(
          value: selectedUid,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: 'Choose employee',
            hintStyle: const TextStyle(color: greyText, fontSize: 13),
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              color: primary,
            ),
            filled: true,
            fillColor: const Color(0xFFF8F7FC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE7E4EF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFFE7E4EF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: primary, width: 1.4),
            ),
          ),
          items: docs.map((doc) {
            final data = doc.data();

            return DropdownMenuItem<String>(
              value: doc.id,
              child: Text(
                (data['name'] ?? data['email'] ?? doc.id).toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: darkText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
          onChanged: saving
              ? null
              : (value) {
                  setState(() {
                    selectedUid = value;
                  });
                },
        );
      },
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Assign WFH',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7542E8), Color(0xFF9570EE)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assign Work From Home',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 7),
                          Text(
                            'Select an employee and assign their WFH dates.',
                            style: TextStyle(
                              color: Color(0xFFEDE5FF),
                              fontSize: 11,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 43,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // EMPLOYEE
              sectionTitle('Select Employee', Icons.person_outline_rounded),

              const SizedBox(height: 11),

              employeeDropdown(),

              const SizedBox(height: 25),

              // DATE SELECTION
              sectionTitle('Assign WFH Dates', Icons.calendar_month_outlined),

              const SizedBox(height: 11),

              Row(
                children: [
                  dateCard(
                    title: 'From Date',
                    date: fromDate,
                    icon: Icons.calendar_today_outlined,
                    onTap: () => pickDate(true),
                  ),
                  const SizedBox(width: 12),
                  dateCard(
                    title: 'To Date',
                    date: toDate,
                    icon: Icons.event_outlined,
                    onTap: () => pickDate(false),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              dateSummary(),

              const SizedBox(height: 25),

              // ASSIGN BUTTON
              SizedBox(
                width: double.infinity,
                height: 51,
                child: ElevatedButton(
                  onPressed: saving ? null : saveAssignment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primary.withOpacity(0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline, size: 19),
                            SizedBox(width: 9),
                            Text(
                              'Assign WFH Dates',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 18),

              // INFORMATION CARD
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFE8E8EF)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: primary, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Assigned dates will be visible to the selected employee. '
                        'Employees can apply for WFH only within their assigned dates. '
                        'They cannot edit the assigned dates.',
                        style: TextStyle(
                          color: greyText,
                          fontSize: 11,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
