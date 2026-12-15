import 'dart:typed_data';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:file_saver/file_saver.dart';
import 'package:leave_application/machine_api/screen/admin/all_employee_leave_details_screen.dart';

const Color adminPrimary = Color(0xFF173867);
const Color adminBackground = Color(0xFFF5F7FB);

// Read-only UID mapping from the authentication migration preview.
// Keys are current enquad.net Firebase UIDs; values are their legacy UIDs.
// No Firestore documents are modified by this report.
const Map<String, String> legacyUidByNewUid = {
  '641IB2RUGZQAgUg3DCoC3hKEVG92': 'syCmVrVTNNd1RIiS3SGkezJVRwy2',
  '7Gn1J3Sh6CPi181ub4rMD38RcD43': 'pvy6FbfIJGMZdQgMtHyzUCSDYX42',
  'Jf9SovbJ6JVZ8MloZvBLVqqScJm1': 'IJYaMPYpjQTqlyJIgvoOgouLAey2',
  'KNKavBzdTxSKPtvvcOwjLl0xYTu2': 'tVXiA9gPfnXlVVJCMSeyJHrp70A2',
  'POUUlJ09cLSMugbDGUIwr4ZGtjq1': 'NTt9q8gJfVYg1Kyvq0xsiU7bXbZ2',
  'QIyYlTN9CYPdLCaPiF797WhodH12': 'Ica6OZ5tmNMIF9NUObEzSlnGSq53',
  'SgmmUBblSjMmxdnLh6UbpOXP2gn1': 'rImQQtzDkAWeROLvmE3K5TvTnRD2',
  'UjrusiPj8SS5pjEZnCsudnmo0N82': 'Rt6skmasyOOaqYlSmssYCuvUrjB3',
  'aiisw08pApfkq1d5NucIbyuI2BL2': 'SnRoZAEMXGXh2AolYKfkaCa5Nzs2',
  'ckoXDtphfTZ6rMrB4qlKPI4txzf1': 'QbtdxCJPCeatxpdtHIhT2OJ8gZt1',
  'lKSxVOyaI5SvIJSsEoK3uNAN2Pp1': 'K912aFcagxew6xLvpZOpeZ2UKvG3',
  'nqudvQDL7UQM1EIvaMsSbjDUILE2': 'DejIYIfVY0cMGpniSCKJCmhLEAI2',
  'pEH3h9CgwCMiS7YJz5lHbeEAaxH2': 'PLKww75IvfXtteZHSSuhsapKAS42',
  'pNJjN4hQ4KQ2g01QKTSyPyqe2hg1': 'miKPWdIEa6Xvtq5wBzv46KeMFBh1',
  'piVeI6JG26hglPHTCvPGLQoUsX13': 'mem8hXgh7tTxK4vpSU5mtbsgxLa2',
  'xzi2fatxSvT6fYwL25xJzh8dC6z2': 'WEOAJrQsOlgI8X2fDSikrnTOko63',
  'yeiwGy7IalPk7q8J4AfVVyTPkvr2': 'LeLoDWm1UBVnTwbLm01FIkaRiNp2',
};

class AllEmployeeLeaveDetailsScreenExcel extends StatefulWidget {
  const AllEmployeeLeaveDetailsScreenExcel({super.key});

  @override
  State<AllEmployeeLeaveDetailsScreenExcel> createState() =>
      _AllEmployeeLeaveDetailsScreenState();
}

class _AllEmployeeLeaveDetailsScreenState
    extends State<AllEmployeeLeaveDetailsScreenExcel> {
  final TextEditingController searchController = TextEditingController();

  late Future<List<EmployeeLeaveReport>> reportFuture;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    reportFuture = loadReport();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // LOAD EMPLOYEES AND LEAVE REQUESTS
  // --------------------------------------------------

  Future<List<EmployeeLeaveReport>> loadReport() async {
    final firestore = FirebaseFirestore.instance;

    final results = await Future.wait([
      firestore.collection('users').get(),
      firestore.collection('leave_requests').get(),
    ]);

    final employeeDocs = results[0] as QuerySnapshot<Map<String, dynamic>>;

    final leaveDocs = results[1] as QuerySnapshot<Map<String, dynamic>>;

    final Map<String, List<Map<String, dynamic>>> leaveMap = {};

    for (final doc in leaveDocs.docs) {
      final data = doc.data();

      final uid = (data['uid'] ?? '').toString();

      if (uid.isEmpty) continue;

      leaveMap.putIfAbsent(uid, () => []);
      leaveMap[uid]!.add(data);
    }

    final List<EmployeeLeaveReport> reports = [];

    for (final employee in employeeDocs.docs) {
      final data = employee.data();

      final uid = employee.id;

      final name =
          (data['name'] ??
                  data['fullName'] ??
                  data['employeeName'] ??
                  data['displayName'] ??
                  'Unknown Employee')
              .toString();

      final email = (data['email'] ?? '').toString();

      final employeeId =
          (data['employeeId'] ??
                  data['empId'] ??
                  data['employeeCode'] ??
                  employee.id)
              .toString();

      // Change this fallback if your allocation differs.
      final totalLeaves = _toDouble(
        data['totalLeaves'] ?? data['leaveBalanceTotal'] ?? 13,
      );

      // Combine current and legacy leave requests for this employee.
      // This is read-only: existing Firestore documents remain unchanged.
      final legacyUid = legacyUidByNewUid[uid];
      final requests = <Map<String, dynamic>>[
        ...?leaveMap[uid],
        if (legacyUid != null) ...?leaveMap[legacyUid],
      ];

      final List<LeaveDateEntry> entries = [];

      double usedDays = 0;

      for (final request in requests) {
        final status = (request['status'] ?? 'Pending').toString();

        final days = _toDouble(request['days']);
        final leaveType = (request['leaveType'] ?? 'Leave').toString();

        // Newer requests store the exact selected dates. Older migrated
        // requests may not have selectedDates, so fall back to fromDate
        // and toDate for those legacy records.
        final selectedDates = request['selectedDates'];
        var validDateCount = 0;

        if (selectedDates is List && selectedDates.isNotEmpty) {
          for (final selectedDate in selectedDates) {
            final date = _getDate(selectedDate);
            if (date == null) continue;

            validDateCount++;
            entries.add(
              LeaveDateEntry(
                date: DateTime(date.year, date.month, date.day),
                leaveType: leaveType,
                status: status,
              ),
            );
          }
        } else {
          // Legacy record fallback. Use the stored date range only when
          // selectedDates is absent/empty; never override explicit dates.
          final fromDate = _getDate(request['fromDate']);
          final toDate = _getDate(request['toDate']) ?? fromDate;

          if (fromDate != null && toDate != null) {
            var current = DateTime(fromDate.year, fromDate.month, fromDate.day);
            final last = DateTime(toDate.year, toDate.month, toDate.day);

            // Guard against malformed/reversed ranges and unreasonable data.
            if (!last.isBefore(current) &&
                last.difference(current).inDays <= 60) {
              while (!current.isAfter(last)) {
                validDateCount++;
                entries.add(
                  LeaveDateEntry(
                    date: current,
                    leaveType: leaveType,
                    status: status,
                  ),
                );
                current = current.add(const Duration(days: 1));
              }
            }
          }
        }

        // Count approved days only when at least one date could be resolved.
        if (status.toLowerCase() == 'approved' && validDateCount > 0) {
          usedDays += days;
        }
      }

      entries.sort((a, b) => a.date.compareTo(b.date));

      reports.add(
        EmployeeLeaveReport(
          uid: uid,
          employeeId: employeeId,
          name: name,
          email: email,
          totalLeaves: totalLeaves,
          usedDays: usedDays,
          entries: entries,
        ),
      );
    }

    reports.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return reports;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _getDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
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

  // --------------------------------------------------
  // EXPORT REPORT
  // Exports the currently visible (search-filtered) employees.
  // These operations only read report data; Firestore is not modified.
  // --------------------------------------------------

  Future<void> _exportExcel(List<EmployeeLeaveReport> employees) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final excel = Excel.createExcel();
      final sheet = excel['Leave Report'];
      final maxDates = employees.fold<int>(
        0,
        (maximum, employee) => employee.entries.length > maximum
            ? employee.entries.length
            : maximum,
      );

      final headers = <CellValue>[
        TextCellValue('Sr. No.'),
        TextCellValue('Employee ID'),
        TextCellValue('Employee Name'),
        TextCellValue('Email'),
        TextCellValue('Total Leaves'),
        TextCellValue('Leaves Used'),
        TextCellValue('Balance'),
        for (var i = 0; i < maxDates; i++) TextCellValue('Leave ${i + 1}'),
      ];
      sheet.appendRow(headers);

      for (var i = 0; i < employees.length; i++) {
        final employee = employees[i];
        final balance = employee.totalLeaves - employee.usedDays;
        sheet.appendRow([
          IntCellValue(i + 1),
          TextCellValue(employee.employeeId),
          TextCellValue(employee.name),
          TextCellValue(employee.email),
          DoubleCellValue(employee.totalLeaves),
          DoubleCellValue(employee.usedDays),
          DoubleCellValue(balance),
          for (var j = 0; j < maxDates; j++)
            TextCellValue(
              j < employee.entries.length
                  ? '${_formatDate(employee.entries[j].date)} | ${employee.entries[j].leaveType} | ${employee.entries[j].status}'
                  : '-',
            ),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Could not generate Excel file.');

      final fileName =
          'employee_leave_report_${DateTime.now().millisecondsSinceEpoch}';
      final fileBytes = Uint8List.fromList(bytes);

      // Android: save directly to the public Downloads folder.
      // Other platforms: use the normal platform save location.
      final savedPath = Platform.isAndroid
          ? await FileSaver.instance.saveToDownloads(
              name: fileName,
              bytes: fileBytes,
              fileExtension: 'xlsx',
              mimeType: MimeType.microsoftExcel,
            )
          : await FileSaver.instance.saveFile(
              name: fileName,
              bytes: fileBytes,
              fileExtension: 'xlsx',
              mimeType: MimeType.microsoftExcel,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Excel report saved successfully.\n$savedPath')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Excel export failed: $error')));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPdf(List<EmployeeLeaveReport> employees) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final document = pw.Document();
      final maxDates = employees.fold<int>(
        0,
        (maximum, employee) => employee.entries.length > maximum
            ? employee.entries.length
            : maximum,
      );

      final headers = <String>[
        'Sr.',
        'Employee ID',
        'Employee Name',
        'Total',
        'Used',
        'Balance',
        for (var i = 0; i < maxDates; i++) 'Leave ${i + 1}',
      ];

      final rows = <List<String>>[
        for (var i = 0; i < employees.length; i++)
          [
            '${i + 1}',
            employees[i].employeeId,
            employees[i].name,
            employees[i].totalLeaves.toStringAsFixed(0),
            employees[i].usedDays.toStringAsFixed(
              employees[i].usedDays % 1 == 0 ? 0 : 1,
            ),
            (employees[i].totalLeaves - employees[i].usedDays).toStringAsFixed(
              0,
            ),
            for (var j = 0; j < maxDates; j++)
              j < employees[i].entries.length
                  ? '${_formatDate(employees[i].entries[j].date)}\n${employees[i].entries[j].leaveType}\n${employees[i].entries[j].status}'
                  : '-',
          ],
      ];

      document.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a3.landscape,
          margin: const pw.EdgeInsets.all(22),
          build: (context) => [
            pw.Text(
              'All Employees Leave Report',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: headers,
              data: rows,
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8,
              ),
              cellStyle: const pw.TextStyle(fontSize: 7),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFEAF0FA),
              ),
              cellAlignment: pw.Alignment.center,
              headerAlignment: pw.Alignment.center,
              border: pw.TableBorder.all(
                color: const PdfColor.fromInt(0xFFD8E1EF),
                width: 0.5,
              ),
            ),
          ],
        ),
      );

      final bytes = await document.save();
      final fileName =
          'employee_leave_report_${DateTime.now().millisecondsSinceEpoch}';

      // Android: save directly to the public Downloads folder.
      // Other platforms: use the normal platform save location.
      final savedPath = Platform.isAndroid
          ? await FileSaver.instance.saveToDownloads(
              name: fileName,
              bytes: bytes,
              fileExtension: 'pdf',
              mimeType: MimeType.pdf,
            )
          : await FileSaver.instance.saveFile(
              name: fileName,
              bytes: bytes,
              fileExtension: 'pdf',
              mimeType: MimeType.pdf,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF report saved successfully.\n$savedPath')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('PDF export failed: $error')));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // --------------------------------------------------
  // EMPLOYEE TABLE
  // --------------------------------------------------

  Widget _headerCell(String text, double width) {
    return Container(
      width: width,
      height: 54,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: Color(0xFFEAF0FA),
        border: BoxBorder.all(
          color: Color(0xFFD8E1EF),
          // right: BorderSide(color: Color(0xFFD8E1EF)),
          //  bottom: BorderSide(color: Color(0xFFD8E1EF)),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: adminPrimary,
        ),
      ),
    );
  }

  Widget _dataCell(
    String text,
    double width, {
    Color? background,
    Color? textColor,
    bool bold = false,
  }) {
    return Container(
      width: width,
      height: 58,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: background ?? Colors.white,
        border: BoxBorder.all(
          color: Color(0xFFE2E8F0),
          // right: BorderSide(color: Color(0xFFE2E8F0)),
          // bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10,
          fontWeight: bold ? FontWeight.bold : FontWeight.w500,
          color: textColor ?? const Color(0xFF334155),
        ),
      ),
    );
  }

  Widget _buildTable(List<EmployeeLeaveReport> employees) {
    const double srWidth = 48;
    const double idWidth = 85;
    const double nameWidth = 145;
    const double totalWidth = 85;
    const double usedWidth = 75;
    const double balanceWidth = 75;
    const double dateWidth = 112;

    int maxDates = 0;

    for (final employee in employees) {
      if (employee.entries.length > maxDates) {
        maxDates = employee.entries.length;
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _headerCell('Sr. No.', srWidth),
              _headerCell('Employee ID', idWidth),
              _headerCell('Employee Name', nameWidth),
              _headerCell('Total Leaves', totalWidth),
              _headerCell('Leaves Used', usedWidth),
              _headerCell('Balance', balanceWidth),

              for (int i = 0; i < maxDates; i++)
                _headerCell('Leave ${i + 1}', dateWidth),
            ],
          ),

          ...List.generate(employees.length, (index) {
            final employee = employees[index];

            final balance = employee.totalLeaves - employee.usedDays;

            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AllEmployeeLeaveDetailsScreen(
                      // employeeId: employee.uid,
                      // employeeName: employee.name,
                    ),
                  ),
                );
              },
              child: Row(
                children: [
                  _dataCell('${index + 1}', srWidth),

                  _dataCell(employee.employeeId, idWidth),

                  _dataCell(employee.name, nameWidth, bold: true),

                  _dataCell(
                    employee.totalLeaves.toStringAsFixed(0),
                    totalWidth,
                  ),

                  _dataCell(
                    employee.usedDays.toStringAsFixed(
                      employee.usedDays % 1 == 0 ? 0 : 1,
                    ),
                    usedWidth,
                    textColor: const Color(0xFFDC2626),
                    bold: true,
                  ),

                  _dataCell(
                    balance.toStringAsFixed(balance % 1 == 0 ? 0 : 1),
                    balanceWidth,
                    textColor: balance >= 0
                        ? const Color(0xFF15803D)
                        : const Color(0xFFDC2626),
                    bold: true,
                  ),

                  for (int i = 0; i < maxDates; i++)
                    if (i < employee.entries.length)
                      _dateCell(employee.entries[i], dateWidth)
                    else
                      _dataCell('-', dateWidth),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _dateCell(LeaveDateEntry entry, double width) {
    return Container(
      width: width,
      height: 58,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _statusBackground(entry.status),
        border: BoxBorder.all(
          color: Color(0xFFD8E1EF),
          // right: BorderSide(color: Color(0xFFD8E1EF)),
          //  bottom: BorderSide(color: Color(0xFFD8E1EF)),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _formatDate(entry.date),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _statusColor(entry.status),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            entry.leaveType,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, color: _statusColor(entry.status)),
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
      backgroundColor: adminBackground,
      appBar: AppBar(
        backgroundColor: adminPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'All Employees Leave Report',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Download report',
            enabled: !_isExporting,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download),
            onSelected: (format) {
              // Export the same employee list currently displayed after search.
              reportFuture.then((allEmployees) {
                if (!mounted) return;
                final search = searchController.text.trim().toLowerCase();
                final visibleEmployees = allEmployees.where((employee) {
                  return employee.name.toLowerCase().contains(search) ||
                      employee.employeeId.toLowerCase().contains(search) ||
                      employee.email.toLowerCase().contains(search);
                }).toList();

                if (format == 'excel') {
                  _exportExcel(visibleEmployees);
                } else if (format == 'pdf') {
                  _exportPdf(visibleEmployees);
                }
              });
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'excel',
                child: Row(
                  children: [
                    Icon(Icons.table_view, color: Colors.green),
                    SizedBox(width: 10),
                    Text('Download Excel'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Download PDF'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              setState(() {
                reportFuture = loadReport();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<EmployeeLeaveReport>>(
        future: reportFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load leave report.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allEmployees = snapshot.data!;

          final search = searchController.text.trim().toLowerCase();

          final employees = allEmployees.where((employee) {
            return employee.name.toLowerCase().contains(search) ||
                employee.employeeId.toLowerCase().contains(search) ||
                employee.email.toLowerCase().contains(search);
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Employee Leave Records',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172033),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${employees.length} employees found',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search employee name or ID...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Status legend
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 15,
                  children: [
                    _legend('Approved', const Color(0xFF15803D)),
                    _legend('Pending', const Color(0xFFD97706)),
                    _legend('Rejected', const Color(0xFFDC2626)),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Expanded(
                child: employees.isEmpty
                    ? const Center(child: Text('No employees found.'))
                    : Container(
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: BoxBorder.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SingleChildScrollView(
                            child: _buildTable(employees),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _legend(String title, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          title,
          style: const TextStyle(fontSize: 10, color: Color(0xFF475569)),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// REPORT MODELS
// --------------------------------------------------

class EmployeeLeaveReport {
  final String uid;
  final String employeeId;
  final String name;
  final String email;
  final double totalLeaves;
  final double usedDays;
  final List<LeaveDateEntry> entries;

  EmployeeLeaveReport({
    required this.uid,
    required this.employeeId,
    required this.name,
    required this.email,
    required this.totalLeaves,
    required this.usedDays,
    required this.entries,
  });
}

class LeaveDateEntry {
  final DateTime date;
  final String leaveType;
  final String status;

  LeaveDateEntry({
    required this.date,
    required this.leaveType,
    required this.status,
  });
}
