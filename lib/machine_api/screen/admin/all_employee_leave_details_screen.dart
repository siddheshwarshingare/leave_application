import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const Color adminPrimary = Color(0xFF173867);
const Color adminBackground = Color(0xFFF5F7FB);

class AllEmployeeLeaveDetailsScreen extends StatefulWidget {
  const AllEmployeeLeaveDetailsScreen({super.key});

  @override
  State<AllEmployeeLeaveDetailsScreen> createState() =>
      _AllEmployeeLeaveDetailsScreenState();
}

class _AllEmployeeLeaveDetailsScreenState
    extends State<AllEmployeeLeaveDetailsScreen> {
  final TextEditingController searchController = TextEditingController();

  late Future<QuerySnapshot<Map<String, dynamic>>> employeesFuture;

  @override
  void initState() {
    super.initState();

    employeesFuture = FirebaseFirestore.instance.collection('users').get();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String getEmployeeName(Map<String, dynamic> data) {
    final name =
        data['name'] ??
        data['fullName'] ??
        data['employeeName'] ??
        data['displayName'];

    final result = name?.toString().trim() ?? '';

    return result.isEmpty ? 'Unknown Employee' : result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: adminBackground,
      appBar: AppBar(
        backgroundColor: adminPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'All Employees',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: employeesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load employees.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final employees = snapshot.data!.docs;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Employee Leave Records',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Select an employee to view their complete leave history.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search employee name...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Builder(
                  builder: (context) {
                    final search = searchController.text.trim().toLowerCase();

                    final filteredEmployees = employees.where((employee) {
                      final data = employee.data();
                      final name = getEmployeeName(data).toLowerCase();

                      final email = (data['email'] ?? '')
                          .toString()
                          .toLowerCase();

                      return name.contains(search) || email.contains(search);
                    }).toList();

                    if (filteredEmployees.isEmpty) {
                      return const Center(child: Text('No employees found.'));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: filteredEmployees.length,
                      itemBuilder: (context, index) {
                        final employee = filteredEmployees[index];
                        final data = employee.data();

                        final employeeName = getEmployeeName(data);

                        final email = (data['email'] ?? '').toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 11),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: const Color(0xFFE8EDF4)),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                radius: 23,
                                backgroundColor: const Color(0xFFEAF0FA),
                                child: Text(
                                  employeeName.isNotEmpty
                                      ? employeeName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: adminPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              title: Text(
                                employeeName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF172033),
                                ),
                              ),
                              subtitle: email.isNotEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        email,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    )
                                  : null,
                              trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: Color(0xFF94A3B8),
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EmployeeLeaveHistoryScreen(
                                      employeeId: employee.id,
                                      employeeName: employeeName,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// EMPLOYEE LEAVE HISTORY SCREEN
// ============================================================

class EmployeeLeaveHistoryScreen extends StatelessWidget {
  final String employeeId;
  final String employeeName;

  const EmployeeLeaveHistoryScreen({
    super.key,
    required this.employeeId,
    required this.employeeName,
  });

  DateTime? _getDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _getDate(value);

    if (date == null) return 'Date unavailable';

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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFF15803D);
      case 'rejected':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFFD97706);
    }
  }

  Color _statusBackground(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFFDCFCE7);
      case 'rejected':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFFEF3C7);
    }
  }

  Widget _summaryCard(String title, int count, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EDF4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 9),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leaveCard(Map<String, dynamic> data) {
    final leaveType = (data['leaveType'] ?? 'Leave').toString();
    final status = (data['status'] ?? 'Pending').toString();

    final daysValue = data['days'];
    final days = daysValue is num
        ? daysValue.toString()
        : (daysValue?.toString() ?? '0');

    Color statusColor;
    Color statusBg;

    switch (status.toLowerCase()) {
      case 'approved':
        statusColor = const Color(0xFF15803D);
        statusBg = const Color(0xFFDCFCE7);
        break;
      case 'rejected':
        statusColor = const Color(0xFFDC2626);
        statusBg = const Color(0xFFFEE2E2);
        break;
      default:
        statusColor = const Color(0xFFD97706);
        statusBg = const Color(0xFFFEF3C7);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  leaveType,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172033),
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 16,
                color: adminPrimary,
              ),
              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  '${_formatDate(data['fromDate'])} - '
                  '${_formatDate(data['toDate'])}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475569),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              Text(
                '$days ${days == '1' ? 'day' : 'days'}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: adminPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: adminBackground,
      appBar: AppBar(
        backgroundColor: adminPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Employee Leave History',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('leave_requests')
            .where('uid', isEqualTo: employeeId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load leave history.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.toList();

          // Newest leave requests first.
          docs.sort((a, b) {
            final aDate =
                _getDate(a.data()['createdAt']) ??
                DateTime.fromMillisecondsSinceEpoch(0);

            final bDate =
                _getDate(b.data()['createdAt']) ??
                DateTime.fromMillisecondsSinceEpoch(0);

            return bDate.compareTo(aDate);
          });

          int approved = 0;
          int pending = 0;
          int rejected = 0;
          double totalUsedDays = 0;

          for (final doc in docs) {
            final data = doc.data();

            final status = (data['status'] ?? 'Pending')
                .toString()
                .toLowerCase();

            final daysValue = data['days'];
            final days = daysValue is num
                ? daysValue.toDouble()
                : double.tryParse(daysValue?.toString() ?? '0') ?? 0;

            if (status == 'approved') {
              approved++;
              totalUsedDays += days;
            } else if (status == 'pending') {
              pending++;
            } else if (status == 'rejected') {
              rejected++;
            }
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE8EDF4)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: Color(0xFFEAF0FA),
                            child: Icon(
                              Icons.person_outline,
                              color: adminPrimary,
                              size: 27,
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF172033),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${totalUsedDays.toStringAsFixed(totalUsedDays % 1 == 0 ? 0 : 1)} Days',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: adminPrimary,
                                  ),
                                ),
                                Text(
                                  '${docs.length} total leave records',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Leave Summary',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),

                    const SizedBox(height: 11),

                    Row(
                      children: [
                        _summaryCard(
                          'Approved',
                          approved,
                          const Color(0xFF15803D),
                          Icons.check_circle_outline,
                        ),
                        const SizedBox(width: 9),
                        _summaryCard(
                          'Pending',
                          pending,
                          const Color(0xFFD97706),
                          Icons.pending_actions,
                        ),
                        const SizedBox(width: 9),
                        _summaryCard(
                          'Rejected',
                          rejected,
                          const Color(0xFFDC2626),
                          Icons.cancel_outlined,
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Complete Leave History',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(35),
                        child: Center(
                          child: Text(
                            'No leave history found for this employee.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      )
                    else
                      ...docs.map((doc) => _leaveCard(doc.data())),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
