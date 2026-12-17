// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:emailjs/emailjs.dart' as emailjs;
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:leave_application/screens/leave_screen.dart';

// import '../machine_api/screen/admin/to_admin_seletion_screen.dart';

// class ApplyWFHScreen extends StatefulWidget {
//   const ApplyWFHScreen({super.key});

//   @override
//   State<ApplyWFHScreen> createState() => _ApplyWFHScreenState();
// }

// class _ApplyWFHScreenState extends State<ApplyWFHScreen> {
//   final formKey = GlobalKey<FormState>();
//   final reasonController = TextEditingController();
//   // ==========================================================
//   // TO / CC EMPLOYEE SELECTION
//   // ==========================================================
//   final Set<String> selectedToEmails = {};

//   List<Map<String, String>> employees = [];

//   List<Map<String, String>> admins = [];

//   final Set<String> selectedCcEmails = {};

//   bool loadingEmployees = false;

//   static const int maxCcEmployees = 100;
//   // ==========================================================
//   // INIT
//   // ==========================================================
//   // ==========================================================
//   // LOAD EMPLOYEES + ADMINS
//   // ==========================================================

//   // ==========================================================
//   // SECTION LABEL
//   // ==========================================================

//   Widget sectionLabel(String text) {
//     return Padding(
//       padding: const EdgeInsets.only(left: 2, bottom: 7),
//       child: Text(
//         text,
//         style: const TextStyle(
//           fontSize: 12,
//           fontWeight: FontWeight.w600,
//           color: Color(0xFF777777),
//         ),
//       ),
//     );
//   }

//   Future<void> loadEmployeesAndAdmins() async {
//     try {
//       if (mounted) {
//         setState(() {
//           loadingEmployees = true;
//         });
//       }

//       final User? currentUser = FirebaseAuth.instance.currentUser;

//       final QuerySnapshot employeeSnapshot = await FirebaseFirestore.instance
//           .collection('users')
//           .where('role', isEqualTo: 'Employee')
//           .get();

//       final QuerySnapshot adminSnapshot = await FirebaseFirestore.instance
//           .collection('users')
//           .where('role', isEqualTo: 'admin')
//           .get();

//       final List<Map<String, String>> loadedEmployees = [];
//       final List<Map<String, String>> loadedAdmins = [];

//       final Set<String> addedEmails = {};

//       final String currentUserEmail =
//           currentUser?.email?.trim().toLowerCase() ?? '';

//       // ========================================================
//       // EMPLOYEES
//       // ========================================================

//       for (final QueryDocumentSnapshot doc in employeeSnapshot.docs) {
//         final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

//         final String email = data['email']?.toString().trim() ?? '';

//         final String name = data['name']?.toString().trim() ?? '';

//         if (email.isEmpty) {
//           continue;
//         }

//         if (email.toLowerCase() == currentUserEmail) {
//           continue;
//         }

//         final String normalizedEmail = email.toLowerCase();

//         if (addedEmails.contains(normalizedEmail)) {
//           continue;
//         }

//         addedEmails.add(normalizedEmail);

//         loadedEmployees.add({
//           'uid': doc.id,
//           'name': name.isEmpty ? email : name,
//           'email': email,
//           'role': 'Employee',
//         });
//       }

//       // ========================================================
//       // ADMINS
//       // ========================================================

//       for (final QueryDocumentSnapshot doc in adminSnapshot.docs) {
//         final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

//         final String email = data['email']?.toString().trim() ?? '';

//         final String name = data['name']?.toString().trim() ?? '';

//         if (email.isEmpty) {
//           continue;
//         }

//         if (email.toLowerCase() == currentUserEmail) {
//           continue;
//         }

//         final String normalizedEmail = email.toLowerCase();

//         if (addedEmails.contains(normalizedEmail)) {
//           continue;
//         }

//         addedEmails.add(normalizedEmail);

//         loadedEmployees.add({
//           'uid': doc.id,
//           'name': name.isEmpty ? email : name,
//           'email': email,
//           'role': 'admin',
//         });

//         loadedAdmins.add({
//           'uid': doc.id,
//           'name': name.isEmpty ? email : name,
//           'email': email,
//           'role': 'admin',
//         });
//       }

//       // ========================================================
//       // SORT
//       // ========================================================

//       loadedEmployees.sort(
//         (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
//       );

//       loadedAdmins.sort(
//         (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
//       );

//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         employees = loadedEmployees;
//         admins = loadedAdmins;
//         loadingEmployees = false;
//       });

//       debugPrint("C-OFF CC EMPLOYEES = ${employees.length}");
//       debugPrint("C-OFF TO ADMINS = ${admins.length}");
//     } catch (e) {
//       debugPrint("Failed to load employees/admins: $e");

//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         loadingEmployees = false;
//       });
//     }
//   }
//   // ==========================================================
//   // TO ADMIN SELECTOR
//   // ==========================================================

//   Future<void> _openToAdminSelector() async {
//     final Set<String> initialSelection = Set<String>.from(selectedToEmails);

//     final Set<String>? result = await showDialog<Set<String>>(
//       context: context,
//       barrierDismissible: true,
//       builder: (_) {
//         return ToAdminSelectionDialog(
//           admins: admins,
//           initialSelection: initialSelection,
//         );
//       },
//     );

//     if (!mounted || result == null) {
//       return;
//     }

//     setState(() {
//       selectedToEmails
//         ..clear()
//         ..addAll(result);
//     });

//     debugPrint("SELECTED TO ADMINS = $selectedToEmails");
//   }

//   Widget _buildToAdminSelector() {
//     final bool hasSelection = selectedToEmails.isNotEmpty;

//     String displayText;

//     if (!hasSelection) {
//       displayText = "Select admins";
//     } else if (selectedToEmails.length == 1) {
//       final String email = selectedToEmails.first;

//       final Map<String, String>? admin = admins
//           .cast<Map<String, String>?>()
//           .firstWhere((item) => item?['email'] == email, orElse: () => null);

//       displayText = admin?['name'] ?? email;
//     } else {
//       displayText = "${selectedToEmails.length} admins selected";
//     }

//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: const Color(0xFFE5E7EB)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(.03),
//             blurRadius: 10,
//             offset: const Offset(0, 3),
//           ),
//         ],
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(16),
//         onTap: loadingEmployees ? null : _openToAdminSelector,
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
//           child: Row(
//             children: [
//               Container(
//                 width: 38,
//                 height: 38,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFEFF6FF),
//                   borderRadius: BorderRadius.circular(11),
//                 ),
//                 child: const Icon(
//                   Icons.people_alt_rounded,
//                   color: Color(0xFF2563EB),
//                   size: 20,
//                 ),
//               ),

//               const SizedBox(width: 12),

//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       "To Admins",
//                       style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
//                     ),

//                     const SizedBox(height: 4),

//                     Text(
//                       loadingEmployees ? "Loading admins..." : displayText,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: hasSelection
//                             ? const Color(0xFF172033)
//                             : const Color(0xFF94A3B8),
//                       ),
//                     ),

//                     if (hasSelection && selectedToEmails.length == 1) ...[
//                       const SizedBox(height: 2),
//                       Text(
//                         selectedToEmails.first,
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                         style: const TextStyle(
//                           fontSize: 10,
//                           color: Color(0xFF64748B),
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),
//               ),

//               const SizedBox(width: 8),

//               const Icon(
//                 Icons.keyboard_arrow_down_rounded,
//                 color: Color(0xFF64748B),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//   // ==========================================================
//   // CC SELECTOR
//   // ==========================================================

//   Widget buildCcEmployeeSelector() {
//     String displayText;

//     if (selectedCcEmails.isEmpty) {
//       displayText = "Select employees/admins";
//     } else if (selectedCcEmails.length == 1) {
//       final String email = selectedCcEmails.first;

//       final Map<String, String>? employee = employees
//           .cast<Map<String, String>?>()
//           .firstWhere((item) => item?['email'] == email, orElse: () => null);

//       displayText = employee?['name'] ?? email;
//     } else {
//       displayText = "${selectedCcEmails.length} employees selected";
//     }

//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: const Color(0xFFE5E7EB)),
//       ),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(14),
//         onTap: loadingEmployees ? null : openCcEmployeeSelector,
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
//           child: Row(
//             children: [
//               Container(
//                 width: 38,
//                 height: 38,
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF0E9FF),
//                   borderRadius: BorderRadius.circular(11),
//                 ),
//                 child: const Icon(
//                   Icons.people_alt_rounded,
//                   color: Color(0xFF6D28D9),
//                   size: 20,
//                 ),
//               ),

//               const SizedBox(width: 12),

//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       "CC Employees",
//                       style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
//                     ),

//                     const SizedBox(height: 4),

//                     Text(
//                       loadingEmployees ? "Loading employees..." : displayText,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: selectedCcEmails.isEmpty
//                             ? const Color(0xFF94A3B8)
//                             : const Color(0xFF172033),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               const Icon(
//                 Icons.keyboard_arrow_down_rounded,
//                 color: Color(0xFF64748B),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Future<void> openCcEmployeeSelector() async {
//     final Set<String> initialSelection = Set<String>.from(selectedCcEmails);

//     final Set<String>? result = await showDialog<Set<String>>(
//       context: context,
//       barrierDismissible: true,
//       builder: (_) {
//         return CcEmployeeSelectionDialog(
//           employees: employees,
//           initialSelection: initialSelection,
//           maxSelection: maxCcEmployees,
//         );
//       },
//     );

//     if (!mounted || result == null) {
//       return;
//     }

//     setState(() {
//       selectedCcEmails
//         ..clear()
//         ..addAll(result);
//     });
//   }

//   // ============================================================
//   // STATE
//   // ============================================================

//   DateTime? fromDate;
//   DateTime? toDate;
//   String? assignedWfhId;
//   bool loadingAssignment = true;

//   double totalDays = 0;

//   /// Employee-specific weekly offs.
//   /// Example:
//   /// ["Saturday", "Sunday"]
//   List<String> employeeWeeklyOff = [];

//   bool loading = false;

//   /// WFH is fixed. No dropdown is required.
//   final String requestType = "WFH";

//   // ============================================================
//   // INIT
//   // ============================================================

//   @override
//   void initState() {
//     super.initState();
//     loadEmployeeWeeklyOff();
//     loadAssignedWfhDates();
//     loadEmployeesAndAdmins();
//   }

//   // ============================================================
//   // DISPOSE
//   // ============================================================

//   @override
//   void dispose() {
//     reasonController.dispose();
//     super.dispose();
//   }

//   // ============================================================
//   // LOAD ADMIN-ASSIGNED WFH DATES (READ ONLY)
//   // ============================================================
//   Future<void> loadAssignedWfhDates() async {
//     try {
//       final user = FirebaseAuth.instance.currentUser;
//       if (user == null) throw Exception('User is not logged in');
//       final snap = await FirebaseFirestore.instance
//           .collection('wfh_assignments')
//           .where('uid', isEqualTo: user.uid)
//           .get();
//       if (snap.docs.isEmpty) {
//         if (!mounted) return;
//         setState(() {
//           loadingAssignment = false;
//           fromDate = null;
//           toDate = null;
//         });
//         return;
//       }
//       // Use the newest assignment; previous assignment records remain as history.
//       final docs = [...snap.docs];
//       docs.sort((a, b) {
//         final av = a.data()['createdAt'];
//         final bv = b.data()['createdAt'];
//         final ad = av is Timestamp
//             ? av.toDate()
//             : DateTime.fromMillisecondsSinceEpoch(0);
//         final bd = bv is Timestamp
//             ? bv.toDate()
//             : DateTime.fromMillisecondsSinceEpoch(0);
//         return bd.compareTo(ad);
//       });
//       final doc = docs.first;
//       final data = doc.data();
//       final from = data['fromDate'];
//       final to = data['toDate'];
//       if (from is! Timestamp || to is! Timestamp)
//         throw Exception('Assigned dates are invalid');
//       if (!mounted) return;
//       setState(() {
//         assignedWfhId = doc.id;
//         fromDate = DateTime(
//           from.toDate().year,
//           from.toDate().month,
//           from.toDate().day,
//         );
//         toDate = DateTime(to.toDate().year, to.toDate().month, to.toDate().day);
//         loadingAssignment = false;
//       });
//       calculateTotalDays();
//     } catch (e) {
//       debugPrint('Failed to load assigned WFH dates: $e');
//       if (mounted) setState(() => loadingAssignment = false);
//     }
//   }

//   // ============================================================
//   // LOAD EMPLOYEE WEEKLY OFF
//   // ============================================================

//   Future<void> loadEmployeeWeeklyOff() async {
//     try {
//       final User? user = FirebaseAuth.instance.currentUser;

//       if (user == null) {
//         return;
//       }

//       final DocumentSnapshot userDoc = await FirebaseFirestore.instance
//           .collection('users')
//           .doc(user.uid)
//           .get();

//       if (!userDoc.exists) {
//         return;
//       }

//       final Map<String, dynamic>? data =
//           userDoc.data() as Map<String, dynamic>?;

//       if (data == null) {
//         return;
//       }

//       final dynamic weeklyOffData = data['weeklyOff'];

//       List<String> weeklyOff = [];

//       if (weeklyOffData is List) {
//         weeklyOff = weeklyOffData
//             .map((e) => e.toString().trim())
//             .where((e) => e.isNotEmpty)
//             .toList();
//       }

//       debugPrint("EMPLOYEE WEEKLY OFF = $weeklyOff");

//       if (!mounted) {
//         return;
//       }

//       setState(() {
//         employeeWeeklyOff = weeklyOff;
//       });

//       calculateTotalDays();
//     } catch (e) {
//       debugPrint("Failed to load weekly off: $e");
//     }
//   }

//   // ============================================================
//   // CHECK WEEKLY OFF
//   // ============================================================

//   bool isWeeklyOff(DateTime date, List<String> weeklyOff) {
//     const List<String> dayNames = [
//       "Monday",
//       "Tuesday",
//       "Wednesday",
//       "Thursday",
//       "Friday",
//       "Saturday",
//       "Sunday",
//     ];

//     final String dayName = dayNames[date.weekday - 1];

//     return weeklyOff.contains(dayName);
//   }

//   // ============================================================
//   // CALCULATE WORKING DAYS
//   // ============================================================

//   int calculateWorkingDays(DateTime from, DateTime to, List<String> weeklyOff) {
//     int workingDays = 0;

//     DateTime current = DateTime(from.year, from.month, from.day);

//     final DateTime end = DateTime(to.year, to.month, to.day);

//     while (!current.isAfter(end)) {
//       if (!isWeeklyOff(current, weeklyOff)) {
//         workingDays++;
//       }

//       current = current.add(const Duration(days: 1));
//     }

//     return workingDays;
//   }

//   // ============================================================
//   // CALCULATE TOTAL WFH DAYS
//   // ============================================================

//   double calculateWFHDays(DateTime from, DateTime to, List<String> weeklyOff) {
//     final int workingDays = calculateWorkingDays(from, to, weeklyOff);

//     return workingDays.toDouble();
//   }

//   // ============================================================
//   // CALCULATE TOTAL DAYS FOR UI
//   // ============================================================

//   void calculateTotalDays() {
//     if (fromDate == null || toDate == null) {
//       if (mounted) {
//         setState(() {
//           totalDays = 0;
//         });
//       }

//       return;
//     }

//     final double calculatedDays = calculateWFHDays(
//       fromDate!,
//       toDate!,
//       employeeWeeklyOff,
//     );

//     if (mounted) {
//       setState(() {
//         totalDays = calculatedDays;
//       });
//     }
//   }

//   // ============================================================
//   // DUPLICATE / OVERLAPPING WFH CHECK
//   // ============================================================

//   Future<bool> hasDuplicateWFH(String uid, DateTime from, DateTime to) async {
//     final QuerySnapshot snap = await FirebaseFirestore.instance
//         .collection('leave_requests')
//         .where('uid', isEqualTo: uid)
//         .get();

//     final DateTime selectedFrom = DateTime(from.year, from.month, from.day);

//     final DateTime selectedTo = DateTime(to.year, to.month, to.day);

//     for (final doc in snap.docs) {
//       final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

//       // Only check WFH requests.
//       final String leaveType =
//           data['leaveType']?.toString().trim().toUpperCase() ?? '';

//       if (leaveType != 'WFH') {
//         continue;
//       }

//       final String status = data['status']?.toString().toLowerCase() ?? '';

//       // Rejected/cancelled requests don't block dates.
//       if (status == 'rejected' || status == 'cancelled') {
//         continue;
//       }

//       if (data['fromDate'] == null || data['toDate'] == null) {
//         continue;
//       }

//       final dynamic fromValue = data['fromDate'];
//       final dynamic toValue = data['toDate'];

//       if (fromValue is! Timestamp || toValue is! Timestamp) {
//         continue;
//       }

//       final DateTime existingFromRaw = fromValue.toDate();
//       final DateTime existingToRaw = toValue.toDate();

//       final DateTime existingFrom = DateTime(
//         existingFromRaw.year,
//         existingFromRaw.month,
//         existingFromRaw.day,
//       );

//       final DateTime existingTo = DateTime(
//         existingToRaw.year,
//         existingToRaw.month,
//         existingToRaw.day,
//       );

//       final bool overlap =
//           !(selectedTo.isBefore(existingFrom) ||
//               selectedFrom.isAfter(existingTo));

//       if (overlap) {
//         return true;
//       }
//     }

//     return false;
//   }

//   // ============================================================
//   // PICK FROM DATE
//   // ============================================================

//   Future<void> pickFromDate() async {
//     if (loading) {
//       return;
//     }

//     final DateTime today = DateTime.now();

//     final DateTime? picked = await showDatePicker(
//       context: context,
//       firstDate: DateTime(today.year, today.month, today.day),
//       lastDate: DateTime(2030),
//       initialDate: fromDate ?? today,
//     );

//     if (picked == null) {
//       return;
//     }

//     setState(() {
//       fromDate = DateTime(picked.year, picked.month, picked.day);

//       if (toDate != null && toDate!.isBefore(fromDate!)) {
//         toDate = null;
//       }
//     });

//     calculateTotalDays();
//   }

//   // ============================================================
//   // PICK TO DATE
//   // ============================================================

//   Future<void> pickToDate() async {
//     if (loading) {
//       return;
//     }

//     final DateTime today = DateTime.now();

//     final DateTime? picked = await showDatePicker(
//       context: context,
//       firstDate: fromDate ?? today,
//       lastDate: DateTime(2030),
//       initialDate: toDate ?? fromDate ?? today,
//     );

//     if (picked == null) {
//       return;
//     }

//     setState(() {
//       toDate = DateTime(picked.year, picked.month, picked.day);
//     });

//     calculateTotalDays();
//   }

//   // ============================================================
//   // SUBMIT WFH
//   // ============================================================

//   Future<void> submitWFH() async {
//     if (loading) {
//       return;
//     }
//     if (selectedToEmails.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Please select at least one To Admin")),
//       );

//       return;
//     }

//     // ==========================================================
//     // FORM VALIDATION
//     // ==========================================================

//     if (!formKey.currentState!.validate()) {
//       return;
//     }

//     // ==========================================================
//     // DATE VALIDATION
//     // ==========================================================

//     if (loadingAssignment ||
//         assignedWfhId == null ||
//         fromDate == null ||
//         toDate == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("No WFH dates assigned by Admin")),
//       );

//       return;
//     }

//     if (toDate!.isBefore(fromDate!)) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("To Date cannot be before From Date")),
//       );

//       return;
//     }
//     // if (selectedToEmail == null || selectedToEmail!.trim().isEmpty) {
//     //   ScaffoldMessenger.of(
//     //     context,
//     //   ).showSnackBar(const SnackBar(content: Text("Please select a To Admin")));

//     //   return;
//     // }

//     try {
//       setState(() {
//         loading = true;
//       });

//       // ==========================================================
//       // CURRENT USER
//       // ==========================================================

//       final User? currentUser = FirebaseAuth.instance.currentUser;

//       if (currentUser == null) {
//         throw Exception("User is not logged in");
//       }

//       final String uid = currentUser.uid;
//       if (assignedWfhId == null) throw Exception('No WFH assignment found');
//       final assignmentDoc = await FirebaseFirestore.instance
//           .collection('wfh_assignments')
//           .doc(assignedWfhId)
//           .get();
//       if (!assignmentDoc.exists || assignmentDoc.data()?['uid'] != uid) {
//         throw Exception('WFH assignment not found. Please contact Admin.');
//       }
//       final assignedFrom = assignmentDoc.data()?['fromDate'];
//       final assignedTo = assignmentDoc.data()?['toDate'];
//       if (assignedFrom is! Timestamp ||
//           assignedTo is! Timestamp ||
//           !DateTime(
//             fromDate!.year,
//             fromDate!.month,
//             fromDate!.day,
//           ).isAtSameMomentAs(
//             DateTime(
//               assignedFrom.toDate().year,
//               assignedFrom.toDate().month,
//               assignedFrom.toDate().day,
//             ),
//           ) ||
//           !DateTime(toDate!.year, toDate!.month, toDate!.day).isAtSameMomentAs(
//             DateTime(
//               assignedTo.toDate().year,
//               assignedTo.toDate().month,
//               assignedTo.toDate().day,
//             ),
//           )) {
//         throw Exception('Assigned WFH dates have changed. Reopen this screen.');
//       }

//       // ==========================================================
//       // FETCH EMPLOYEE DATA
//       // ==========================================================

//       final DocumentSnapshot userDoc = await FirebaseFirestore.instance
//           .collection('users')
//           .doc(uid)
//           .get();

//       if (!userDoc.exists) {
//         throw Exception("Employee data not found");
//       }

//       final Map<String, dynamic> userData =
//           userDoc.data() as Map<String, dynamic>;

//       final String employeeName = userData['name']?.toString() ?? "";

//       final String employeeEmail =
//           userData['email']?.toString() ?? currentUser.email ?? "";

//       // ==========================================================
//       // GET WEEKLY OFF FROM FIREBASE
//       // ==========================================================

//       final dynamic weeklyOffData = userData['weeklyOff'];

//       final List<String> weeklyOff = weeklyOffData is List
//           ? weeklyOffData
//                 .map((e) => e.toString().trim())
//                 .where((e) => e.isNotEmpty)
//                 .toList()
//           : <String>[];

//       debugPrint("EMPLOYEE WEEKLY OFF = $weeklyOff");

//       if (mounted) {
//         setState(() {
//           employeeWeeklyOff = weeklyOff;
//         });
//       }

//       // ==========================================================
//       // DUPLICATE WFH CHECK
//       // ==========================================================

//       final bool duplicate = await hasDuplicateWFH(uid, fromDate!, toDate!);

//       if (duplicate) {
//         if (!mounted) {
//           return;
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("WFH already applied for these dates")),
//         );

//         return;
//       }

//       // ==========================================================
//       // CALCULATE WORKING DAYS
//       // ==========================================================

//       final int workingDays = calculateWorkingDays(
//         fromDate!,
//         toDate!,
//         weeklyOff,
//       );

//       debugPrint("WFH WORKING DAYS = $workingDays");

//       // ==========================================================
//       // ONLY WEEKLY OFF SELECTED
//       // ==========================================================

//       if (workingDays <= 0) {
//         if (!mounted) {
//           return;
//         }

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Selected dates contain only weekly off days"),
//           ),
//         );

//         return;
//       }

//       // ==========================================================
//       // FINAL WFH DAYS
//       // ==========================================================

//       final double requestedDays = workingDays.toDouble();

//       debugPrint("FINAL WFH DAYS = $requestedDays");

//       // ==========================================================
//       // SAVE WFH REQUEST
//       // ==========================================================

//       final Map<String, dynamic> wfhData = {
//         "uid": uid,

//         "employeeName": employeeName,

//         "employeeEmail": employeeEmail,

//         "leaveType": "WFH",

//         "wfhAssignmentId": assignedWfhId,

//         "leaveDuration": "Full Day",

//         "days": requestedDays,

//         "fromDate": Timestamp.fromDate(fromDate!),

//         "toDate": Timestamp.fromDate(toDate!),

//         "reason": reasonController.text.trim(),

//         "emergency": false,

//         "halfDaySession": null,

//         "status": "Pending",

//         "createdAt": FieldValue.serverTimestamp(),

//         // ==========================================================
//         // EMAIL RECIPIENTS
//         // ==========================================================
//         "toEmails": selectedToEmails.toList(),

//         "ccEmails": selectedCcEmails.toList(),

//         //      "ccEmails": selectedCcEmails.toList(),
//       };

//       await FirebaseFirestore.instance
//           .collection('leave_requests')
//           .add(wfhData);

//       // ==========================================================
//       // FETCH APPROVER EMAILS
//       // ==========================================================

//       // final DocumentSnapshot approverDoc = await FirebaseFirestore.instance
//       //     .collection('email_recipients')
//       //     .doc('leave_approvers')
//       //     .get();

//       // final List<String> notifyEmails = [];

//       // if (approverDoc.exists) {
//       //   final Map<String, dynamic> approverData =
//       //       approverDoc.data() as Map<String, dynamic>;

//       //   if (approverData['active'] == true) {
//       //     final String? primaryEmail = approverData['primaryEmail']
//       //         ?.toString()
//       //         .trim();

//       //     final String? secondaryEmail = approverData['secondaryEmail']
//       //         ?.toString()
//       //         .trim();

//       //     if (primaryEmail != null && primaryEmail.isNotEmpty) {
//       //       notifyEmails.add(primaryEmail);
//       //     }

//       //     if (secondaryEmail != null &&
//       //         secondaryEmail.isNotEmpty &&
//       //         secondaryEmail != primaryEmail) {
//       //       notifyEmails.add(secondaryEmail);
//       //     }
//       //   }
//       // }

//       // debugPrint("WFH notification emails: $notifyEmails");

//       // ==========================================================
//       // SEND EMAIL
//       // ==========================================================
//       // SELECTED TO ADMIN EMAILS
//       // ==========================================================

//       final List<String> notifyEmails = selectedToEmails
//           .map((email) => email.trim())
//           .where((email) => email.isNotEmpty)
//           .toSet()
//           .toList();

//       debugPrint("SELECTED WFH TO EMAILS = $notifyEmails");
//       // ==========================================================

//       //  for (final String receiverEmail in notifyEmails) {
//       try {
//         await emailjs.send(
//           'service_90wr32y',
//           'template_mga5feh',
//           {
//             'to_email': notifyEmails,

//             //"toEmails": selectedToEmails.toList(),
//             "cc_email": selectedCcEmails.toList(),
//             'request_type': 'WFH',

//             'employee_name': employeeName,
//             'employee_email': employeeEmail,

//             'leave_type': 'WFH',

//             'leave_duration': 'Full Day',

//             'half_day_session': '-',

//             'from_date': _formatDate(fromDate!),
//             'to_date': _formatDate(toDate!),

//             'days': _formatLeaveDays(requestedDays),

//             'worked_dates': '-',

//             'emergency': 'No',

//             'reason': reasonController.text.trim(),

//             'status': 'Pending',
//           },
//           emailjs.Options(
//             publicKey: '8erlfJzc6WZtfnz0o',
//             privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
//           ),
//         );

//         debugPrint("WFH email sent to: $notifyEmails");
//       } catch (emailError) {
//         debugPrint(
//           "Failed to send WFH email to "
//           "$notifyEmails: $emailError",
//         );
//       }
//       //   }

//       // ==========================================================
//       // ADMIN NOTIFICATION
//       // ==========================================================

//       await FirebaseFirestore.instance.collection('notifications').add({
//         "role": "admin",

//         "uid": null,

//         "title": "New WFH Request",

//         "body":
//             "$employeeName applied for WFH "
//             "(${_formatLeaveDays(requestedDays)} day(s))",

//         "isRead": false,

//         "createdAt": FieldValue.serverTimestamp(),
//       });

//       // ==========================================================
//       // SUCCESS
//       // ==========================================================

//       if (!mounted) {
//         return;
//       }

//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(const SnackBar(content: Text("WFH Applied Successfully")));

//       Navigator.pop(context);
//     } catch (e) {
//       debugPrint("Submit WFH error: $e");

//       if (!mounted) {
//         return;
//       }

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text(e.toString().replaceFirst("Exception: ", ""))),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           loading = false;
//         });
//       }
//     }
//   }

//   // ============================================================
//   // FORMAT DAYS
//   // ============================================================

//   String _formatLeaveDays(double days) {
//     if (days % 1 == 0) {
//       return days.toInt().toString();
//     }

//     return days.toString();
//   }

//   // ============================================================
//   // SECTION LABEL
//   // ============================================================

//   Widget _sectionLabel(String title) {
//     return Padding(
//       padding: const EdgeInsets.only(left: 3, bottom: 8),
//       child: Text(
//         title,
//         style: const TextStyle(
//           fontSize: 13,
//           fontWeight: FontWeight.w700,
//           color: Color(0xFF172033),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // DATE CARD
//   // ============================================================

//   Widget _dateCard({
//     required String title,
//     required DateTime? date,
//     required IconData icon,
//     required VoidCallback onTap,
//   }) {
//     final bool selected = date != null;

//     return InkWell(
//       borderRadius: BorderRadius.circular(16),
//       onTap: loading ? null : onTap,
//       child: Container(
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//             color: selected ? const Color(0xFFC4B5FD) : const Color(0xFFE5E7EB),
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(.03),
//               blurRadius: 10,
//               offset: const Offset(0, 3),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Container(
//                   width: 34,
//                   height: 34,
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFF0E9FF),
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                   child: Icon(icon, size: 18, color: const Color(0xFF6D28D9)),
//                 ),

//                 const Spacer(),

//                 const Icon(
//                   Icons.arrow_forward_ios_rounded,
//                   size: 13,
//                   color: Color(0xFF94A3B8),
//                 ),
//               ],
//             ),

//             const SizedBox(height: 12),

//             Text(
//               title,
//               style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
//             ),

//             const SizedBox(height: 4),

//             Text(
//               selected
//                   ? "${date.day.toString().padLeft(2, '0')} "
//                         "${_monthName(date.month)} "
//                         "${date.year}"
//                   : "Select date",
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.w700,
//                 color: selected
//                     ? const Color(0xFF172033)
//                     : const Color(0xFF94A3B8),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // MONTH NAME
//   // ============================================================

//   String _monthName(int month) {
//     const List<String> months = [
//       "Jan",
//       "Feb",
//       "Mar",
//       "Apr",
//       "May",
//       "Jun",
//       "Jul",
//       "Aug",
//       "Sep",
//       "Oct",
//       "Nov",
//       "Dec",
//     ];

//     return months[month - 1];
//   }

//   // ============================================================
//   // FORMAT DATE
//   // ============================================================

//   String _formatDate(DateTime date) {
//     return "${date.day.toString().padLeft(2, '0')}/"
//         "${date.month.toString().padLeft(2, '0')}/"
//         "${date.year}";
//   }

//   // ============================================================
//   // BUILD
//   // ============================================================

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF7F8FC),

//       appBar: AppBar(
//         title: const Text(
//           "Apply WFH",
//           style: TextStyle(fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: Colors.white,
//         foregroundColor: Colors.black,
//       ),

//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
//         child: Form(
//           key: formKey,
//           child: ListView(
//             physics: const BouncingScrollPhysics(),
//             children: [
//               // ========================================================
//               // REQUEST TYPE
//               // ========================================================
//               _sectionLabel("Request Type"),

//               Container(
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: const Color(0xFFE5E7EB)),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withOpacity(.03),
//                       blurRadius: 10,
//                       offset: const Offset(0, 3),
//                     ),
//                   ],
//                 ),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 42,
//                       height: 42,
//                       decoration: BoxDecoration(
//                         color: const Color(0xFFF0E9FF),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: const Icon(
//                         Icons.home_work_rounded,
//                         color: Color(0xFF6D28D9),
//                       ),
//                     ),

//                     const SizedBox(width: 12),

//                     const Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             "Work From Home",
//                             style: TextStyle(
//                               fontSize: 15,
//                               fontWeight: FontWeight.w700,
//                               color: Color(0xFF172033),
//                             ),
//                           ),

//                           SizedBox(height: 3),

//                           Text(
//                             "Apply for working remotely",
//                             style: TextStyle(
//                               fontSize: 11,
//                               color: Color(0xFF64748B),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),

//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 10,
//                         vertical: 6,
//                       ),
//                       decoration: BoxDecoration(
//                         color: const Color(0xFFEDE9FE),
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: const Text(
//                         "WFH",
//                         style: TextStyle(
//                           fontSize: 11,
//                           fontWeight: FontWeight.w700,
//                           color: Color(0xFF6D28D9),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               const SizedBox(height: 18),

//               // ========================================================
//               // REASON
//               // ========================================================
//               _sectionLabel("Reason"),

//               Container(
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: const Color(0xFFE5E7EB)),
//                 ),
//                 child: TextFormField(
//                   controller: reasonController,

//                   maxLines: 4,

//                   enabled: !loading,

//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w500,
//                     color: Color(0xFF172033),
//                   ),

//                   decoration: const InputDecoration(
//                     hintText: "Tell us why you want to work from home...",

//                     hintStyle: TextStyle(
//                       color: Color(0xFF9CA3AF),
//                       fontSize: 13,
//                     ),

//                     prefixIcon: Padding(
//                       padding: EdgeInsets.only(left: 14, right: 8, top: 14),
//                       child: Icon(
//                         Icons.notes_rounded,
//                         color: Color(0xFF6D28D9),
//                       ),
//                     ),

//                     prefixIconConstraints: BoxConstraints(
//                       minWidth: 45,
//                       minHeight: 45,
//                     ),

//                     border: InputBorder.none,

//                     contentPadding: EdgeInsets.all(16),
//                   ),

//                   validator: (value) {
//                     if (value == null || value.trim().isEmpty) {
//                       return "Enter reason";
//                     }

//                     if (value.trim().length < 10) {
//                       return "Reason too short";
//                     }

//                     return null;
//                   },
//                 ),
//               ),

//               const SizedBox(height: 18),

//               // =================================================
//               // TO ADMIN
//               // =================================================
//               sectionLabel("To"),

//               // buildToAdminSelector(),
//               _buildToAdminSelector(),
//               const SizedBox(height: 17),

//               // =================================================
//               // CC EMPLOYEES / ADMINS
//               // =================================================
//               sectionLabel("CC"),

//               buildCcEmployeeSelector(),

//               if (selectedCcEmails.isNotEmpty)
//                 Padding(
//                   padding: const EdgeInsets.only(top: 7, left: 4),
//                   child: Text(
//                     "${selectedCcEmails.length} employee/admin(s) "
//                     "will receive this C-Off email in CC.",
//                     style: const TextStyle(
//                       fontSize: 10,
//                       color: Color(0xFF64748B),
//                     ),
//                   ),
//                 ),

//               const SizedBox(height: 17),
//               // ========================================================
//               // DATES
//               // ========================================================
//               _sectionLabel("Admin Assigned WFH Dates"),

//               if (loadingAssignment) const LinearProgressIndicator(),
//               if (!loadingAssignment && fromDate == null)
//                 const Padding(
//                   padding: EdgeInsets.only(bottom: 10),
//                   child: Text(
//                     "No WFH dates assigned by Admin yet.",
//                     style: TextStyle(color: Colors.red, fontSize: 12),
//                   ),
//                 ),

//               Row(
//                 children: [
//                   Expanded(
//                     child: _dateCard(
//                       title: "From Date",
//                       date: fromDate,
//                       icon: Icons.calendar_today_rounded,
//                       onTap: () {},
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   Expanded(
//                     child: _dateCard(
//                       title: "To Date",
//                       date: toDate,
//                       icon: Icons.event_rounded,
//                       onTap: () {},
//                     ),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 18),

//               // ========================================================
//               // SUMMARY
//               // ========================================================
//               if (fromDate != null && toDate != null) _buildWFHSummary(),

//               if (fromDate != null && toDate != null)
//                 const SizedBox(height: 18),

//               // ========================================================
//               // INFO
//               // ========================================================
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                     colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
//                   ),
//                   borderRadius: BorderRadius.circular(18),
//                   border: Border.all(color: const Color(0xFFDDD6FE)),
//                 ),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 44,
//                       height: 44,
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(13),
//                       ),
//                       child: const Icon(
//                         Icons.info_outline_rounded,
//                         color: Color(0xFF6D28D9),
//                       ),
//                     ),

//                     const SizedBox(width: 12),

//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           const Text(
//                             "WFH Request",
//                             style: TextStyle(
//                               fontSize: 14,
//                               fontWeight: FontWeight.w700,
//                               color: Color(0xFF312E81),
//                             ),
//                           ),

//                           const SizedBox(height: 3),

//                           Text(
//                             employeeWeeklyOff.isEmpty
//                                 ? "Loading weekly off..."
//                                 : "Weekly offs (${employeeWeeklyOff.join(', ')}) are automatically excluded.",
//                             style: const TextStyle(
//                               fontSize: 11,
//                               color: Color(0xFF6B7280),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ),

//               const SizedBox(height: 22),

//               // ========================================================
//               // SUBMIT BUTTON
//               // ========================================================
//               SizedBox(
//                 width: double.infinity,
//                 height: 56,
//                 child: ElevatedButton(
//                   onPressed: loading ? null : submitWFH,

//                   style: ElevatedButton.styleFrom(
//                     elevation: 0,

//                     backgroundColor: const Color(0xFF6D28D9),

//                     disabledBackgroundColor: const Color(0xFFB8A5E8),

//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(17),
//                     ),
//                   ),

//                   child: AnimatedSwitcher(
//                     duration: const Duration(milliseconds: 250),

//                     child: loading
//                         ? const SizedBox(
//                             key: ValueKey("loading"),
//                             width: 24,
//                             height: 24,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2.5,
//                             ),
//                           )
//                         : const Row(
//                             key: ValueKey("submit"),
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Icon(
//                                 Icons.send_rounded,
//                                 color: Colors.white,
//                                 size: 19,
//                               ),

//                               SizedBox(width: 9),

//                               Text(
//                                 "Submit WFH Request",
//                                 style: TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 15,
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                             ],
//                           ),
//                   ),
//                 ),
//               ),

//               const SizedBox(height: 10),

//               const Center(
//                 child: Text(
//                   "Your WFH request will be sent for approval",
//                   style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
//                 ),
//               ),

//               const SizedBox(height: 20),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // WFH SUMMARY UI
//   // ============================================================

//   Widget _buildWFHSummary() {
//     final int workingDays = calculateWorkingDays(
//       fromDate!,
//       toDate!,
//       employeeWeeklyOff,
//     );

//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: const Color(0xFFE5E7EB)),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 42,
//             height: 42,
//             decoration: BoxDecoration(
//               color: const Color(0xFFF0E9FF),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const Icon(
//               Icons.home_work_rounded,
//               color: Color(0xFF6D28D9),
//             ),
//           ),

//           const SizedBox(width: 12),

//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   "Total WFH",
//                   style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
//                 ),

//                 const SizedBox(height: 3),

//                 Text(
//                   totalDays == 0
//                       ? "No working days"
//                       : "${_formatLeaveDays(totalDays)} "
//                             "day${totalDays == 1 ? '' : 's'}",
//                   style: const TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.w800,
//                     color: Color(0xFF312E81),
//                   ),
//                 ),

//                 const SizedBox(height: 4),

//                 Text(
//                   "$workingDays working day${workingDays == 1 ? '' : 's'} in selected range",
//                   style: const TextStyle(
//                     fontSize: 10,
//                     color: Color(0xFF6B7280),
//                   ),
//                 ),

//                 if (employeeWeeklyOff.isNotEmpty) ...[
//                   const SizedBox(height: 3),

//                   Text(
//                     "Weekly off: ${employeeWeeklyOff.join(', ')}",
//                     style: const TextStyle(
//                       fontSize: 10,
//                       color: Color(0xFF6B7280),
//                     ),
//                   ),
//                 ],
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:leave_application/services/notification_service.dart';
import '../machine_api/screen/admin/to_admin_seletion_screen.dart';
import 'package:flutter/material.dart';
import 'package:leave_application/screens/leave_screen.dart';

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

      // ========================================================
      // EMPLOYEES
      // ========================================================

      for (final QueryDocumentSnapshot doc in employeeSnapshot.docs) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        final String email = data['email']?.toString().trim() ?? '';

        final String name = data['name']?.toString().trim() ?? '';

        if (email.isEmpty) {
          continue;
        }

        if (email.toLowerCase() == currentUserEmail) {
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

      // ========================================================
      // ADMINS
      // ========================================================

      for (final QueryDocumentSnapshot doc in adminSnapshot.docs) {
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        final String email = data['email']?.toString().trim() ?? '';

        final String name = data['name']?.toString().trim() ?? '';

        if (email.isEmpty) {
          continue;
        }

        if (email.toLowerCase() == currentUserEmail) {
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

      // ========================================================
      // SORT
      // ========================================================

      loadedEmployees.sort(
        (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
      );

      loadedAdmins.sort(
        (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        employees = loadedEmployees;
        admins = loadedAdmins;
        loadingEmployees = false;
      });

      debugPrint("C-OFF CC EMPLOYEES = ${employees.length}");
      debugPrint("C-OFF TO ADMINS = ${admins.length}");
    } catch (e) {
      debugPrint("Failed to load employees/admins: $e");

      if (!mounted) {
        return;
      }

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

    final Set<String>? result = await showDialog<Set<String>>(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return ToAdminSelectionDialog(
          admins: admins,
          initialSelection: initialSelection,
        );
      },
    );

    if (!mounted || result == null) {
      return;
    }

    setState(() {
      selectedToEmails
        ..clear()
        ..addAll(result);
    });

    debugPrint("SELECTED TO ADMINS = $selectedToEmails");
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
            color: Colors.black.withOpacity(.03),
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
                  color: Color(0xFF2563EB),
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
                  color: const Color(0xFFF0E9FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Color(0xFF6D28D9),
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

    final Set<String>? result = await showDialog<Set<String>>(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return CcEmployeeSelectionDialog(
          employees: employees,
          initialSelection: initialSelection,
          maxSelection: maxCcEmployees,
        );
      },
    );

    if (!mounted || result == null) {
      return;
    }

    setState(() {
      selectedCcEmails
        ..clear()
        ..addAll(result);
    });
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
    loadEmployeesAndAdmins();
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

    // Keep the original To-recipient requirement. CC remains optional.
    if (selectedToEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one To Admin")),
      );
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
        "toEmails": selectedToEmails.toList(),
        "ccEmails": selectedCcEmails.toList(),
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

      // Send informational email to selected To and CC recipients.
      // Selection does not create an approval workflow; request is already Approved.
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
              'from_date': _formatDate(fromDate!),
              'to_date': _formatDate(toDate!),
              'days': _formatLeaveDays(requestedDays),
              'worked_dates': '-',
              'emergency': 'No',
              'reason': reasonController.text.trim(),
              'status': 'Approved',
            },
            emailjs.Options(
              publicKey: '8erlfJzc6WZtfnz0o',
              privateKey: 'wRTOsFZnkQi6yxQX7D-rF',
            ),
          );
          debugPrint(
            'WFH notification email sent. To: $toRecipients CC: $ccRecipients',
          );
        } catch (emailError) {
          // Keep the saved and auto-approved request even if email delivery fails.
          debugPrint('WFH email delivery failed: $emailError');
        }
      }

      // ==========================================================
      // ADMIN NOTIFICATION
      // ==========================================================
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
            "title": "WFH Auto-Approved",
            "body": "$employeeName applied for WFH.",
            "isRead": false,
            "createdAt": FieldValue.serverTimestamp(),
          });
      final pushSent = await NotificationService.sendPushForNotification(
        notificationRef.id,
      );

      debugPrint("WFH ADMIN PUSH SENT = $pushSent");
      debugPrint("WFH SELECTED ADMIN UIDS = $selectedAdminUids");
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
                            "You can apply for any date, including weekly offs and public holidays. To and CC are only for email notifications; WFH is auto-approved.",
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
                  "Your WFH request is automatically approved. To/CC receive an email notification.",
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
                  "$workingDays calendar day${workingDays == 1 ? '' : 's'} in selected range",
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

    if (!mounted) {
      return;
    }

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
    if (!mounted) {
      return;
    }

    if (checked) {
      if (selectedEmails.contains(email)) {
        return;
      }

      if (selectedEmails.length >= widget.maxSelection) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "You can select maximum "
              "${widget.maxSelection} employees.",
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
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),

      title: Row(
        children: [
          const Expanded(
            child: Text(
              "Select CC Employees",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF0E9FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "${selectedEmails.length}/${widget.maxSelection}",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6D28D9),
              ),
            ),
          ),
        ],
      ),

      content: SizedBox(
        width: double.maxFinite,
        height: 480,
        child: Column(
          children: [
            // ==============================================
            // SEARCH
            // ==============================================
            TextField(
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
                    color: Color(0xFF6D28D9),
                    width: 1.5,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ==============================================
            // SELECTED COUNT INFO
            // ==============================================
            Align(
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

            const SizedBox(height: 8),

            // ==============================================
            // EMPLOYEE LIST
            // ==============================================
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
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,

                      itemCount: filteredEmployees.length,

                      separatorBuilder: (_, __) {
                        return const Divider(height: 1);
                      },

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

                          activeColor: const Color(0xFF6D28D9),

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
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: _cancel,
          child: const Text(
            "Cancel",
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ),

        ElevatedButton(
          onPressed: _done,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6D28D9),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            "Done",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
