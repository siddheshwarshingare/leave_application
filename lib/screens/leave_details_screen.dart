import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:leave_application/constants/app_colors.dart';

class LeaveDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const LeaveDetailsScreen({super.key, required this.data});

  List<DateTime> _getSelectedLeaveDates() {
    final dates = data['selectedDates'];

    if (dates is List && dates.isNotEmpty) {
      final result = <DateTime>[];

      for (final item in dates) {
        if (item is Timestamp) {
          result.add(item.toDate());
        } else if (item is DateTime) {
          result.add(item);
        }
      }

      result.sort();
      return result;
    }

    final from = data['fromDate'];
    final to = data['toDate'];

    DateTime? start;
    DateTime? end;

    if (from is Timestamp) {
      start = from.toDate();
    } else if (from is DateTime) {
      start = from;
    }

    if (to is Timestamp) {
      end = to.toDate();
    } else if (to is DateTime) {
      end = to;
    }

    if (start != null && end != null) {
      final result = <DateTime>[];

      DateTime current = DateTime(start.year, start.month, start.day);
      final lastDate = DateTime(end.year, end.month, end.day);

      while (!current.isAfter(lastDate)) {
        if (current.weekday != DateTime.saturday &&
            current.weekday != DateTime.sunday) {
          result.add(current);
        }

        current = current.add(const Duration(days: 1));
      }

      return result;
    }

    return [];
  }

  Widget _buildSelectedDatesCard() {
    final dates = _getSelectedLeaveDates();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.listItemCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Selected Leave Dates",
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                "${dates.length} Dates",
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cardBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: dates.map((date) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lightBlueAppBar,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.cardBlue.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  DateFormat("EEE, dd MMM yyyy").format(date),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cardBlue,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color;

    switch (status.toLowerCase()) {
      case "approved":
        color = const Color(0xFF16A34A);
        break;

      case "rejected":
        color = const Color(0xFFDC2626);
        break;

      case "pending":
        color = const Color(0xFFD97706);
        break;

      default:
        color = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle({required IconData icon, required String title}) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.cardBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: AppColors.cardBlue),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _dateItem({
    required String title,
    required dynamic timestamp,
    required IconData icon,
    required Color color,
  }) {
    DateTime? date;

    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppColors.textGrey,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            date == null ? "-" : DateFormat("dd MMM yyyy").format(date),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: color.withOpacity(0.85),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111936),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _employeeInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.scaffoldBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: AppColors.textGrey,
            size: 18,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDays(dynamic value) {
    final double days = double.tryParse(value?.toString() ?? "0") ?? 0;

    if (days == days.toInt()) {
      return "${days.toInt()} Day${days == 1 ? '' : 's'}";
    }

    return "$days Days";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.only(left: 10),
          child: Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 14,
                  color: AppColors.textDark,
                ),
              ),
            ),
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
        title: const Text(
          "Leave Details",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============================================================
            // HEADER CARD
            // ============================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF102A56), Color(0xFF173867)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF102A56).withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['leaveType']?.toString() ?? "Leave",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data['leaveDuration']?.toString() ?? "",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _statusBadge(data['status']?.toString() ?? "Unknown"),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ============================================================
            // DATE SECTION
            // ============================================================
            _sectionTitle(
              icon: Icons.calendar_month_rounded,
              title: "Leave Period",
            ),

            const SizedBox(height: 10),

            _buildSelectedDatesCard(),

            const SizedBox(height: 15),

            // Container(
            //   width: double.infinity,
            //   padding: const EdgeInsets.all(16),
            //   decoration: BoxDecoration(
            //     color: AppColors.listItemCard,
            //     borderRadius: BorderRadius.circular(14),
            //     border: Border.all(color: AppColors.border),
            //     boxShadow: [
            //       BoxShadow(
            //         color: Colors.black.withOpacity(0.025),
            //         blurRadius: 8,
            //         offset: const Offset(0, 3),
            //       ),
            //     ],
            //   ),
            //   child: Row(
            //     children: [
            //       Expanded(
            //         child: _dateItem(
            //           title: "FROM",
            //           timestamp: data['fromDate'],
            //           icon: Icons.login_rounded,
            //           color: AppColors.cardBlue,
            //         ),
            //       ),
            //       Container(
            //         width: 34,
            //         height: 34,
            //         decoration: BoxDecoration(
            //           color: AppColors.scaffoldBackground,
            //           borderRadius: BorderRadius.circular(10),
            //         ),
            //         child: const Icon(
            //           Icons.arrow_forward_rounded,
            //           color: AppColors.textGrey,
            //           size: 16,
            //         ),
            //       ),
            //       Expanded(
            //         child: _dateItem(
            //           title: "TO",
            //           timestamp: data['toDate'],
            //           icon: Icons.logout_rounded,
            //           color: AppColors.cardPurple,
            //         ),
            //       ),
            //     ],
            //   ),
            // ),
            // const SizedBox(height: 16),

            // ============================================================
            // DAYS + SESSION
            // ============================================================
            Row(
              children: [
                Expanded(
                  child: _infoCard(
                    icon: Icons.timelapse_rounded,
                    title: "Total Days",
                    value: _formatDays(data['days']),
                    color: AppColors.cardPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _infoCard(
                    icon: Icons.access_time_rounded,
                    title: "Duration",
                    value: data['leaveDuration'] == "Half Day Only"
                        ? "${data['halfDaySession'] ?? 'Half Day'}"
                        : "Full Day",
                    color: const Color(0xFF0891B2),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ============================================================
            // REASON
            // ============================================================
            _sectionTitle(icon: Icons.description_rounded, title: "Reason"),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.listItemCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.025),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Container(
                  //   width: 34,
                  //   height: 34,
                  //   decoration: BoxDecoration(
                  //     color: AppColors.cardPurple.withOpacity(0.12),
                  //     borderRadius: BorderRadius.circular(10),
                  //   ),
                  //   child: const Icon(
                  //     Icons.notes_rounded,
                  //     color: AppColors.cardPurple,
                  //     size: 18,
                  //   ),
                  // ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data['reason']?.toString() ?? "No reason provided",
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ============================================================
            // EMPLOYEE INFORMATION
            // ============================================================
            _sectionTitle(
              icon: Icons.person_rounded,
              title: "Employee Information",
            ),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.listItemCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.025),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _employeeInfoRow(
                    icon: Icons.person_outline_rounded,
                    title: "Employee",
                    value: data['employeeName']?.toString() ?? "-",
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  _employeeInfoRow(
                    icon: Icons.email_outlined,
                    title: "Email",
                    value: data['employeeEmail']?.toString() ?? "-",
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  _employeeInfoRow(
                    icon: Icons.warning_amber_rounded,
                    title: "Emergency",
                    value: data['emergency'] == true ? "Yes" : "No",
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ============================================================
            // REQUEST SUMMARY
            // ============================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightBlueAppBar,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBlue.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.cardBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Leave Request Summary",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cardBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data['leaveDuration'] == "Half Day Only"
                              ? "Half day leave • "
                                    "${data['halfDaySession'] ?? ''}"
                              : "${_formatDays(data['days'])} leave request",
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textGrey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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
