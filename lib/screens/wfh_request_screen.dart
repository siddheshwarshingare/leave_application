import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'WFH Requests',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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
