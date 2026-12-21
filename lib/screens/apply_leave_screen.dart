// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:emailjs/emailjs.dart' as emailjs;
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:leave_application/constants/app_colors.dart';
//
// class ApplyLeaveScreen extends StatefulWidget {
//   const ApplyLeaveScreen({super.key});
//
//   @override
//   State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
// }
//
// class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
//   final formKey = GlobalKey<FormState>();
//
//   final reasonController = TextEditingController();
//
//   String? selectedLeaveType;
//   String? halfDaySession;
//
//   DateTime? fromDate;
//   DateTime? toDate;
//   List<DateTime> excludedDates = [];
//
//   bool loading = false;
//   bool emergency = false;
//
//   /// Full Day / Half Day
//   String leaveDuration = "Full Day";
//
//   /// Used only for UI preview
//   double totalDays = 0;
//
//   final List<String> leaveTypes = [
//     "Casual Leave",
//     "Sick Leave",
//     "Paid Leave",
//     "C-OFF",
//   ];
//
//   @override
//   void dispose() {
//     reasonController.dispose();
//     super.dispose();
//   }
//
//   // ----------------------------------------------------------
//   // WEEKLY OFF
//   // ----------------------------------------------------------
//
//   bool isWeeklyOff(DateTime date, List weeklyOff) {
//     final dayName = [
//       "Monday",
//       "Tuesday",
//       "Wednesday",
//       "Thursday",
//       "Friday",
//       "Saturday",
//       "Sunday",
//     ][date.weekday - 1];
//
//     return weeklyOff.contains(dayName);
//   }
//
//   // ----------------------------------------------------------
//   // DATES IN RANGE
//   // ----------------------------------------------------------
//
//   List<DateTime> getDatesInRange(DateTime from, DateTime to) {
//     List<DateTime> dates = [];
//     for (
//       DateTime d = from;
//       !d.isAfter(to);
//       d = d.add(const Duration(days: 1))
//     ) {
//       dates.add(DateTime(d.year, d.month, d.day));
//     }
//     return dates;
//   }
//
//   // ----------------------------------------------------------
//   // CALCULATE WORKING DAYS
//   // ----------------------------------------------------------
//
//   int calculateWorkingDays(DateTime from, DateTime to, List weeklyOff) {
//     int count = 0;
//     final rangeDates = getDatesInRange(from, to);
//
//     for (DateTime d in rangeDates) {
//       if (isWeeklyOff(d, weeklyOff)) continue;
//       // Check if excluded by user
//       if (excludedDates.any(
//         (ex) => ex.year == d.year && ex.month == d.month && ex.day == d.day,
//       )) {
//         continue;
//       }
//       count++;
//     }
//
//     return count;
//   }
//
//   void updateTotalDaysPreview() async {
//     if (fromDate == null || toDate == null) {
//       setState(() {
//         totalDays = 0;
//       });
//       return;
//     }
//
//     if (toDate!.isBefore(fromDate!)) {
//       setState(() {
//         totalDays = 0;
//       });
//       return;
//     }
//
//     final user = FirebaseAuth.instance.currentUser;
//     List weeklyOff = [];
//     if (user != null) {
//       final userDoc = await FirebaseFirestore.instance
//           .collection('users')
//           .doc(user.uid)
//           .get();
//       if (userDoc.exists) {
//         weeklyOff = userDoc['weeklyOff'] ?? [];
//       }
//     }
//
//     int workingDays = calculateWorkingDays(fromDate!, toDate!, weeklyOff);
//
//     setState(() {
//       if (leaveDuration == "Half Day") {
//         totalDays = workingDays * 0.5;
//       } else {
//         totalDays = workingDays.toDouble();
//       }
//     });
//   }
//
//   // ----------------------------------------------------------
//   // FROM DATE
//   // ----------------------------------------------------------
//
//   Future<void> pickFromDate() async {
//     final picked = await showDatePicker(
//       context: context,
//       firstDate: DateTime.now(),
//       lastDate: DateTime(2030),
//       initialDate: fromDate ?? DateTime.now(),
//       builder: (context, child) {
//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: const ColorScheme.light(
//               primary: AppColors.cardBlue,
//               onPrimary: Colors.white,
//               surface: Colors.white,
//               onSurface: Colors.black,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//
//     if (picked != null) {
//       setState(() {
//         fromDate = picked;
//         excludedDates.clear();
//
//         if (toDate != null && toDate!.isBefore(picked)) {
//           toDate = null;
//         }
//       });
//
//       updateTotalDaysPreview();
//     }
//   }
//
//   // ----------------------------------------------------------
//   // TO DATE
//   // ----------------------------------------------------------
//
//   Future<void> pickToDate() async {
//     final picked = await showDatePicker(
//       context: context,
//       firstDate: fromDate ?? DateTime.now(),
//       lastDate: DateTime(2030),
//       initialDate: toDate ?? fromDate ?? DateTime.now(),
//       builder: (context, child) {
//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: const ColorScheme.light(
//               primary: AppColors.cardBlue,
//               onPrimary: Colors.white,
//               surface: Colors.white,
//               onSurface: Colors.black,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//
//     if (picked != null) {
//       setState(() {
//         toDate = picked;
//         excludedDates.clear();
//       });
//
//       updateTotalDaysPreview();
//     }
//   }
//
//   // ----------------------------------------------------------
//   // DUPLICATE LEAVE CHECK
//   // ----------------------------------------------------------
//
//   Future<bool> hasDuplicateLeave(String uid, DateTime from, DateTime to) async {
//     final snap = await FirebaseFirestore.instance
//         .collection('leave_requests')
//         .where('uid', isEqualTo: uid)
//         .get();
//
//     for (final doc in snap.docs) {
//       final existingFrom = (doc['fromDate'] as Timestamp).toDate();
//       final existingTo = (doc['toDate'] as Timestamp).toDate();
//
//       final overlap = !(to.isBefore(existingFrom) || from.isAfter(existingTo));
//
//       if (overlap) {
//         return true;
//       }
//     }
//
//     return false;
//   }
//
//   // ----------------------------------------------------------
//   // DATE FORMAT
//   // ----------------------------------------------------------
//
//   String formatDate(DateTime? date) {
//     if (date == null) {
//       return "";
//     }
//
//     return "${date.day.toString().padLeft(2, '0')} "
//         "${_monthName(date.month)} "
//         "${date.year}";
//   }
//
//   String _monthName(int month) {
//     const months = [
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
//
//     return months[month - 1];
//   }
//
//   // ----------------------------------------------------------
//   // SUBMIT LEAVE
//   // ----------------------------------------------------------
//
//   Future<void> submitLeave() async {
//     if (!formKey.currentState!.validate()) {
//       return;
//     }
//
//     if (fromDate == null || toDate == null) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(const SnackBar(content: Text("Please select dates")));
//       return;
//     }
//
//     if (leaveDuration == "Half Day" && halfDaySession == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Please select First Half or Second Half"),
//         ),
//       );
//       return;
//     }
//
//     try {
//       setState(() {
//         loading = true;
//       });
//
//       final user = FirebaseAuth.instance.currentUser;
//       if (user == null) {
//         throw Exception("User not logged in");
//       }
//
//       final uid = user.uid;
//
//       final approverDoc = await FirebaseFirestore.instance
//           .collection('email_recipients')
//           .doc('leave_approvers')
//           .get();
//
//       if (!approverDoc.exists) {
//         throw Exception("Leave approver configuration not found");
//       }
//
//       if (approverDoc['active'] != true) {
//         throw Exception("Leave email notifications are disabled");
//       }
//
//       final List<String> notifyEmails = [];
//       final primaryEmail = approverDoc['primaryEmail']?.toString().trim();
//       final secondaryEmail = approverDoc['secondaryEmail']?.toString().trim();
//
//       if (primaryEmail != null && primaryEmail.isNotEmpty) {
//         notifyEmails.add(primaryEmail);
//       }
//       if (secondaryEmail != null && secondaryEmail.isNotEmpty) {
//         notifyEmails.add(secondaryEmail);
//       }
//
//       final duplicate = await hasDuplicateLeave(uid, fromDate!, toDate!);
//       if (duplicate) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Leave already applied for these dates"),
//           ),
//         );
//         return;
//       }
//
//       final userDoc = await FirebaseFirestore.instance
//           .collection('users')
//           .doc(uid)
//           .get();
//
//       if (!userDoc.exists) {
//         throw Exception("User information not found");
//       }
//
//       final List weeklyOff = userDoc['weeklyOff'] ?? [];
//
//       final workingDays = calculateWorkingDays(fromDate!, toDate!, weeklyOff);
//
//       if (workingDays <= 0) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text(
//               "Selected dates are weekly off / excluded / holidays",
//             ),
//           ),
//         );
//         return;
//       }
//
//       final double requestedDays = leaveDuration == "Half Day"
//           ? workingDays * 0.5
//           : workingDays.toDouble();
//
//       final balanceDoc = await FirebaseFirestore.instance
//           .collection('toatl_leave')
//           .doc(uid)
//           .get();
//
//       if (!balanceDoc.exists) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Leave balance not found")),
//         );
//         return;
//       }
//
//       final double cl = double.tryParse(balanceDoc['Cl'].toString()) ?? 0;
//       final double sl = double.tryParse(balanceDoc['Sl'].toString()) ?? 0;
//
//       if (selectedLeaveType == "Casual Leave" && requestedDays > cl) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text("Only $cl CL remaining")));
//         return;
//       }
//
//       if (selectedLeaveType == "Sick Leave" && requestedDays > sl) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text("Only $sl SL remaining")));
//         return;
//       }
//
//       await FirebaseFirestore.instance.collection('leave_requests').add({
//         "uid": uid,
//         "employeeName": userDoc['name'],
//         "employeeEmail": userDoc['email'],
//         "leaveType": selectedLeaveType,
//         "leaveDuration": leaveDuration,
//         "halfDaySession": leaveDuration == "Half Day" ? halfDaySession : null,
//         "days": requestedDays,
//         "fromDate": Timestamp.fromDate(fromDate!),
//         "toDate": Timestamp.fromDate(toDate!),
//         "excludedDates": excludedDates
//             .map((d) => Timestamp.fromDate(d))
//             .toList(),
//         "reason": reasonController.text.trim(),
//         "emergency": emergency,
//         "status": "Pending",
//         "createdAt": Timestamp.now(),
//       });
//
//       for (final receiverEmail in notifyEmails) {
//         try {
//           await emailjs.send(
//             'service_90wr32y',
//             'template_mga5feh',
//             {
//               'to_email': receiverEmail,
//               'employee_name': userDoc['name'],
//               'employee_email': userDoc['email'],
//               'leave_type': selectedLeaveType,
//               'from_date': fromDate.toString().split(' ')[0],
//               'to_date': toDate.toString().split(' ')[0],
//               'days': requestedDays.toString(),
//               'reason': reasonController.text.trim(),
//             },
//             emailjs.Options(
//               publicKey: '8erlfJzc6WZtfnz0o',
//               privateKey: const String.fromEnvironment('wRTOsFZnkQi6yxQX7D-rF'),
//             ),
//           );
//         } catch (emailError) {
//           debugPrint("Failed to send leave email: $emailError");
//         }
//       }
//
//       await FirebaseFirestore.instance.collection('notifications').add({
//         "role": "admin",
//         "uid": null,
//         "title": "New Leave Request",
//         "body": "${userDoc['name']} applied for $selectedLeaveType leave",
//         "isRead": false,
//         "createdAt": Timestamp.now(),
//       });
//
//       if (!mounted) return;
//
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Leave Applied Successfully")),
//       );
//
//       Navigator.pop(context);
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text(e.toString())));
//     } finally {
//       if (mounted) {
//         setState(() {
//           loading = false;
//         });
//       }
//     }
//   }
//
//   // ==========================================================
//   // UI HELPERS
//   // ==========================================================
//
//   Widget sectionLabel(String text) {
//     return Padding(
//       padding: const EdgeInsets.only(left: 2, bottom: 6),
//       child: Text(
//         text,
//         style: const TextStyle(
//           fontSize: 12.5,
//           fontWeight: FontWeight.w700,
//           color: AppColors.dashboardTextDark,
//         ),
//       ),
//     );
//   }
//
//   Widget fieldContainer({
//     required Widget child,
//     VoidCallback? onTap,
//     EdgeInsets padding = const EdgeInsets.symmetric(
//       horizontal: 14,
//       vertical: 13,
//     ),
//   }) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(12),
//       child: Container(
//         width: double.infinity,
//         padding: padding,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: const Color(0xFFE8E8EE)),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.03),
//               blurRadius: 6,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: child,
//       ),
//     );
//   }
//
//   Widget calendarIcon() {
//     return const Icon(
//       Icons.calendar_month_outlined,
//       size: 21,
//       color: AppColors.cardBlue,
//     );
//   }
//
//   Widget dateField({
//     required String title,
//     required DateTime? date,
//     required VoidCallback onTap,
//   }) {
//     return fieldContainer(
//       onTap: onTap,
//       child: Row(
//         children: [
//           calendarIcon(),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   title,
//                   style: const TextStyle(
//                     fontSize: 11,
//                     color: Color(0xFF888888),
//                   ),
//                 ),
//                 const SizedBox(height: 3),
//                 Text(
//                   date == null ? "Select date" : formatDate(date),
//                   style: TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w600,
//                     color: date == null
//                         ? const Color(0xFF999999)
//                         : const Color(0xFF292929),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const Icon(
//             Icons.keyboard_arrow_down_rounded,
//             size: 21,
//             color: Color(0xFF777777),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ==========================================================
//   // BUILD EXCLUSION CHIPS
//   // ==========================================================
//
//   Widget _buildDateExclusionWidget() {
//     if (fromDate == null || toDate == null || toDate!.isBefore(fromDate!)) {
//       return const SizedBox.shrink();
//     }
//
//     final dates = getDatesInRange(fromDate!, toDate!);
//     if (dates.length <= 1) return const SizedBox.shrink();
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const SizedBox(height: 12),
//         sectionLabel("Dates in Range (Tap to Exclude)"),
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(color: const Color(0xFFE8E8EE)),
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 "Dates in your selected range. Tap any date to exclude it:",
//                 style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
//               ),
//               const SizedBox(height: 10),
//               Wrap(
//                 spacing: 8,
//                 runSpacing: 8,
//                 children: dates.map((d) {
//                   final isExcluded = excludedDates.any(
//                     (ex) =>
//                         ex.year == d.year &&
//                         ex.month == d.month &&
//                         ex.day == d.day,
//                   );
//
//                   return FilterChip(
//                     label: Text(
//                       formatDate(d),
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: isExcluded
//                             ? Colors.white
//                             : const Color(0xFF6C2BD9),
//                         fontWeight: FontWeight.w600,
//                         decoration: isExcluded
//                             ? TextDecoration.lineThrough
//                             : TextDecoration.none,
//                       ),
//                     ),
//                     selected: isExcluded,
//                     selectedColor: const Color(0xFFE53935), // Red when excluded
//                     backgroundColor: const Color(
//                       0xFFEBF3FC,
//                     ), // Soft blue for date range
//                     side: const BorderSide(color: AppColors.cardBlue, width: 1),
//                     checkmarkColor: Colors.white,
//                     onSelected: (selected) {
//                       setState(() {
//                         if (selected) {
//                           excludedDates.add(DateTime(d.year, d.month, d.day));
//                         } else {
//                           excludedDates.removeWhere(
//                             (ex) =>
//                                 ex.year == d.year &&
//                                 ex.month == d.month &&
//                                 ex.day == d.day,
//                           );
//                         }
//                       });
//                       updateTotalDaysPreview();
//                     },
//                   );
//                 }).toList(),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
//
//   // ==========================================================
//   // BUILD
//   // ==========================================================
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF8F9FD),
//       appBar: AppBar(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         surfaceTintColor: Colors.transparent,
//         centerTitle: true,
//         leading: IconButton(
//           icon: const Icon(
//             Icons.arrow_back_ios_new,
//             size: 19,
//             color: Colors.white,
//           ),
//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),
//         flexibleSpace: Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               colors: [Color(0xFF102A56), Color(0xFF173867)],
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//             ),
//           ),
//         ),
//         title: const Text(
//           "Apply Leave",
//           style: TextStyle(
//             color: Colors.white,
//             fontWeight: FontWeight.w800,
//             fontSize: 16.5,
//           ),
//         ),
//       ),
//       body: SafeArea(
//         child: Form(
//           key: formKey,
//           child: ListView(
//             padding: const EdgeInsets.fromLTRB(12, 16, 12, 25),
//             children: [
//               // =================================================
//               // LEAVE TYPE
//               // =================================================
//               sectionLabel("Leave Type"),
//
//               DropdownButtonFormField<String>(
//                 value: selectedLeaveType,
//                 decoration: InputDecoration(
//                   filled: true,
//                   fillColor: Colors.white,
//                   contentPadding: const EdgeInsets.symmetric(
//                     horizontal: 14,
//                     vertical: 13,
//                   ),
//                   prefixIcon: const Icon(
//                     Icons.work_outline,
//                     color: AppColors.cardBlue,
//                     size: 21,
//                   ),
//                   suffixIcon: const Icon(
//                     Icons.keyboard_arrow_down,
//                     size: 21,
//                     color: Color(0xFF777777),
//                   ),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: BorderSide.none,
//                   ),
//                   enabledBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: const BorderSide(color: Color(0xFFE8E8EE)),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: const BorderSide(
//                       color: AppColors.cardBlue,
//                       width: 1.2,
//                     ),
//                   ),
//                 ),
//                 hint: const Text(
//                   "Select Leave Type",
//                   style: TextStyle(fontSize: 14, color: Color(0xFF999999)),
//                 ),
//                 items: leaveTypes.map((type) {
//                   return DropdownMenuItem<String>(
//                     value: type,
//                     child: Text(
//                       type,
//                       style: const TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   );
//                 }).toList(),
//                 onChanged: (value) {
//                   setState(() {
//                     selectedLeaveType = value;
//                   });
//                 },
//                 validator: (value) {
//                   if (value == null) {
//                     return "Select Leave Type";
//                   }
//                   return null;
//                 },
//               ),
//
//               const SizedBox(height: 17),
//
//               // =================================================
//               // FROM DATE
//               // =================================================
//               sectionLabel("From Date"),
//
//               dateField(
//                 title: "From Date",
//                 date: fromDate,
//                 onTap: pickFromDate,
//               ),
//
//               const SizedBox(height: 13),
//
//               // =================================================
//               // TO DATE
//               // =================================================
//               sectionLabel("To Date"),
//
//               dateField(title: "To Date", date: toDate, onTap: pickToDate),
//
//               // =================================================
//               // EXCLUDE DATES WIDGET
//               // =================================================
//               _buildDateExclusionWidget(),
//
//               const SizedBox(height: 17),
//
//               // =================================================
//               // HALF DAY
//               // =================================================
//               sectionLabel("Half Day"),
//
//               fieldContainer(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 14,
//                   vertical: 4,
//                 ),
//                 child: Row(
//                   children: [
//                     const Text(
//                       "Half Day",
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                     const Spacer(),
//                     Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Radio<String>(
//                           value: "Full Day",
//                           groupValue: leaveDuration,
//                           activeColor: AppColors.cardBlue,
//                           onChanged: (value) {
//                             setState(() {
//                               leaveDuration = "Full Day";
//                               halfDaySession = null;
//                             });
//                             updateTotalDaysPreview();
//                           },
//                         ),
//                         const Text("No", style: TextStyle(fontSize: 13)),
//                       ],
//                     ),
//                     const SizedBox(width: 10),
//                     Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Radio<String>(
//                           value: "Half Day",
//                           groupValue: leaveDuration,
//                           activeColor: AppColors.cardBlue,
//                           onChanged: (value) {
//                             setState(() {
//                               leaveDuration = "Half Day";
//                             });
//                             updateTotalDaysPreview();
//                           },
//                         ),
//                         const Text("Yes", style: TextStyle(fontSize: 13)),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//
//               // =================================================
//               // HALF DAY SESSION
//               // =================================================
//               if (leaveDuration == "Half Day") ...[
//                 const SizedBox(height: 15),
//                 sectionLabel("Half Day Session"),
//                 fieldContainer(
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: RadioListTile<String>(
//                           contentPadding: EdgeInsets.zero,
//                           dense: true,
//                           visualDensity: VisualDensity.compact,
//                           title: const Text(
//                             "First Half",
//                             style: TextStyle(fontSize: 13),
//                           ),
//                           value: "First Half",
//                           groupValue: halfDaySession,
//                           activeColor: AppColors.cardBlue,
//                           onChanged: (value) {
//                             setState(() {
//                               halfDaySession = value;
//                             });
//                           },
//                         ),
//                       ),
//                       Expanded(
//                         child: RadioListTile<String>(
//                           contentPadding: EdgeInsets.zero,
//                           dense: true,
//                           visualDensity: VisualDensity.compact,
//                           title: const Text(
//                             "Second Half",
//                             style: TextStyle(fontSize: 13),
//                           ),
//                           value: "Second Half",
//                           groupValue: halfDaySession,
//                           activeColor: AppColors.cardBlue,
//                           onChanged: (value) {
//                             setState(() {
//                               halfDaySession = value;
//                             });
//                           },
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//
//               const SizedBox(height: 17),
//
//               // =================================================
//               // REASON
//               // =================================================
//               sectionLabel("Reason"),
//
//               TextFormField(
//                 controller: reasonController,
//                 maxLines: 4,
//                 style: const TextStyle(fontSize: 14),
//                 decoration: InputDecoration(
//                   hintText: "Enter reason",
//                   hintStyle: const TextStyle(
//                     color: Color(0xFF999999),
//                     fontSize: 14,
//                   ),
//                   filled: true,
//                   fillColor: Colors.white,
//                   contentPadding: const EdgeInsets.all(14),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: BorderSide.none,
//                   ),
//                   enabledBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: const BorderSide(color: Color(0xFFE8E8EE)),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: const BorderSide(
//                       color: AppColors.cardBlue,
//                       width: 1.2,
//                     ),
//                   ),
//                 ),
//                 validator: (value) {
//                   if (value == null || value.trim().isEmpty) {
//                     return "Enter reason";
//                   }
//                   if (value.trim().length < 10) {
//                     return "Reason too short";
//                   }
//                   return null;
//                 },
//               ),
//
//               const SizedBox(height: 17),
//
//               // =================================================
//               // EMERGENCY LEAVE
//               // =================================================
//               sectionLabel("Emergency Leave"),
//
//               fieldContainer(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 14,
//                   vertical: 3,
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.emergency_outlined,
//                       color: Color(0xFF777777),
//                       size: 21,
//                     ),
//                     const SizedBox(width: 10),
//                     const Expanded(
//                       child: Text(
//                         "Emergency Leave",
//                         style: TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                     ),
//                     Switch(
//                       value: emergency,
//                       activeColor: AppColors.cardBlue,
//                       onChanged: (value) {
//                         setState(() {
//                           emergency = value;
//                         });
//                       },
//                     ),
//                   ],
//                 ),
//               ),
//
//               const SizedBox(height: 17),
//
//               // =================================================
//               // TOTAL DAYS CARD
//               // =================================================
//               if (fromDate != null && toDate != null)
//                 Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 14,
//                   ),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFEBF3FC),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(color: const Color(0xFFD0E2F7)),
//                   ),
//                   child: Row(
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             const Text(
//                               "Total Days",
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color: Color(0xFF777777),
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               totalDays % 1 == 0
//                                   ? "${totalDays.toInt()} ${totalDays == 1 ? "Day" : "Days"}"
//                                   : "$totalDays Days",
//                               style: const TextStyle(
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.bold,
//                                 color: Color(0xFF292929),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       Container(
//                         width: 1,
//                         height: 35,
//                         color: const Color(0xFFB9D7F6),
//                       ),
//                       const SizedBox(width: 20),
//                       const Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Leave Type",
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color: Color(0xFF777777),
//                               ),
//                             ),
//                             SizedBox(height: 4),
//                             Text(
//                               "Selected",
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w600,
//                                 color: Color(0xFF292929),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//
//               const SizedBox(height: 22),
//
//               // =================================================
//               // SUBMIT BUTTON
//               // =================================================
//               Container(
//                 height: 52,
//                 width: double.infinity,
//                 decoration: BoxDecoration(
//                   gradient: const LinearGradient(
//                     colors: [Color(0xFF102A56), Color(0xFF173867)],
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                   ),
//                   borderRadius: BorderRadius.circular(12),
//                   boxShadow: [
//                     BoxShadow(
//                       color: const Color(0xFF102A56).withOpacity(0.25),
//                       blurRadius: 10,
//                       offset: const Offset(0, 4),
//                     ),
//                   ],
//                 ),
//                 child: ElevatedButton(
//                   onPressed: loading ? null : submitLeave,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.transparent,
//                     shadowColor: Colors.transparent,
//                     foregroundColor: Colors.white,
//                     disabledBackgroundColor: Colors.transparent,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   child: AnimatedSwitcher(
//                     duration: const Duration(milliseconds: 250),
//                     child: loading
//                         ? const SizedBox(
//                             key: ValueKey("loading"),
//                             height: 23,
//                             width: 23,
//                             child: CircularProgressIndicator(
//                               color: Colors.white,
//                               strokeWidth: 2.5,
//                             ),
//                           )
//                         : const Text(
//                             "Submit Request",
//                             key: ValueKey("submit"),
//                             style: TextStyle(
//                               fontSize: 15,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
