import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ManageWeeklyOffScreen extends StatefulWidget {
  const ManageWeeklyOffScreen({super.key});

  @override
  State<ManageWeeklyOffScreen> createState() => _ManageWeeklyOffScreenState();
}

class _ManageWeeklyOffScreenState extends State<ManageWeeklyOffScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? selectedUid;

  Set<String> selectedDays = {};

  bool saving = false;

  // ============================================================
  // DAYS
  // ============================================================

  final List<String> weekDays = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
  ];

  // ============================================================
  // USERS
  // ============================================================

  Stream<QuerySnapshot> getEmployees() {
    return _firestore
        .collection('users')
        .where('role', isNotEqualTo: 'admin')
        .snapshots();
  }

  // ============================================================
  // LOAD SELECTED EMPLOYEE WEEKLY OFF
  // ============================================================

  void loadWeeklyOff(Map<String, dynamic> data) {
    final weeklyOff = data['weeklyOff'];

    setState(() {
      if (weeklyOff is List) {
        selectedDays = weeklyOff.map((e) => e.toString()).toSet();
      } else {
        selectedDays = {};
      }
    });
  }

  // ============================================================
  // SEARCH EMPLOYEE
  // ============================================================
  Future<void> showEmployeeSearch(
    List<QueryDocumentSnapshot> employeeList,
  ) async {
    final selectedEmployee = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Employee Search',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _EmployeeSearchSheet(
                  employees: employeeList,
                  selectedUid: selectedUid,
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      },
    );

    if (!mounted || selectedEmployee == null) return;

    final index = employeeList.indexWhere((doc) => doc.id == selectedEmployee);

    if (index == -1) return;

    final data = employeeList[index].data() as Map<String, dynamic>;

    setState(() {
      selectedUid = selectedEmployee;

      final weeklyOff = data['weeklyOff'];

      selectedDays = weeklyOff is List
          ? weeklyOff.map((e) => e.toString()).toSet()
          : <String>{};
    });
  } // ============================================================
  // SAVE WEEKLY OFF
  // ============================================================

  Future<void> saveWeeklyOff() async {
    if (selectedUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an employee")),
      );

      return;
    }

    setState(() {
      saving = true;
    });

    try {
      await _firestore.collection('users').doc(selectedUid).update({
        'weeklyOff': selectedDays.toList(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Weekly off updated successfully"),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error updating weekly off: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  // ============================================================
  // DAY ITEM
  // ============================================================

  Widget dayItem(String day) {
    final isSelected = selectedDays.contains(day);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: selectedUid == null
            ? null
            : () {
                setState(() {
                  if (isSelected) {
                    selectedDays.remove(day);
                  } else {
                    selectedDays.add(day);
                  }
                });
              },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF0E9FF) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF6D28D9)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  day,
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: isSelected
                    ? const Color(0xFF6D28D9)
                    : const Color(0xFF9CA3AF),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF17133A)),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: const Text(
          "Manage Weekly Off",
          style: TextStyle(
            color: Color(0xFF17133A),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: getEmployees(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF6D28D9)),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // EMPLOYEE LIST
          final employeeList = snapshot.data?.docs ?? [];

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(18),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: const Row(
                    children: [
                      Icon(
                        Icons.event_repeat_rounded,
                        color: Color(0xFF6D28D9),
                        size: 28,
                      ),

                      SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Employee Weekly Off",
                              style: TextStyle(
                                color: Color(0xFF17133A),
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            SizedBox(height: 3),

                            Text(
                              "Set different weekly offs for employees",
                              style: TextStyle(
                                color: Color(0xFF8A8FA3),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // ==================================================
                // EMPLOYEE SELECTOR
                // ==================================================
                const Text(
                  "Select Employee",
                  style: TextStyle(
                    color: Color(0xFF17133A),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 8),

                InkWell(
                  onTap: employeeList.isEmpty
                      ? null
                      : () => showEmployeeSearch(employeeList),
                  borderRadius: BorderRadius.circular(14),

                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),

                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0E9FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Color(0xFF6D28D9),
                            size: 18,
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final selectedEmployees = employeeList.where(
                                (doc) => doc.id == selectedUid,
                              );

                              String employeeName = "Choose employee";

                              if (selectedEmployees.isNotEmpty) {
                                final data =
                                    selectedEmployees.first.data()
                                        as Map<String, dynamic>;

                                employeeName =
                                    data['name']?.toString() ?? "Employee";
                              }

                              return Text(
                                employeeName,
                                style: TextStyle(
                                  color: selectedUid == null
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF374151),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
                          ),
                        ),

                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF6B7280),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // ==================================================
                // WEEKLY OFF
                // ==================================================
                const Text(
                  "Select Weekly Off",
                  style: TextStyle(
                    color: Color(0xFF17133A),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                const Text(
                  "You can select one or multiple days",
                  style: TextStyle(color: Color(0xFF8A8FA3), fontSize: 10),
                ),

                const SizedBox(height: 10),

                ...weekDays.map((day) => dayItem(day)),

                const SizedBox(height: 15),

                // ==================================================
                // SAVE BUTTON
                // ==================================================
                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: ElevatedButton(
                    onPressed: saving || selectedUid == null
                        ? null
                        : saveWeeklyOff,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6D28D9),
                      disabledBackgroundColor: const Color(0xFFD1D5DB),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    child: saving
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            "Save Changes",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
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
    );
  }
}

class _EmployeeSearchSheet extends StatefulWidget {
  final List<QueryDocumentSnapshot> employees;
  final String? selectedUid;

  const _EmployeeSearchSheet({
    required this.employees,
    required this.selectedUid,
  });

  @override
  State<_EmployeeSearchSheet> createState() => _EmployeeSearchSheetState();
}

class _EmployeeSearchSheetState extends State<_EmployeeSearchSheet> {
  late final TextEditingController searchController;

  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    searchController = TextEditingController();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final availableHeight = media.size.height - media.viewInsets.bottom - 24;

    final sheetHeight = availableHeight
        .clamp(220.0, media.size.height * 0.85)
        .toDouble();

    final filteredEmployees = widget.employees.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final name = data['name']?.toString() ?? "";

      return name.toLowerCase().contains(searchQuery.trim().toLowerCase());
    }).toList();

    return SizedBox(
      height: sheetHeight,
      child: Column(
        children: [
          const SizedBox(height: 12),

          // HANDLE
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(height: 16),

          // TITLE
          const Text(
            "Select Employee",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17133A),
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            "Search and select an employee",
            style: TextStyle(fontSize: 11, color: Color(0xFF8A8FA3)),
          ),

          // SEARCH FIELD
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              autofocus: true,

              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },

              decoration: InputDecoration(
                hintText: "Search employee...",
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF9CA3AF),
                ),

                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF6D28D9),
                ),

                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          searchController.clear();

                          setState(() {
                            searchQuery = "";
                          });
                        },
                      )
                    : null,

                filled: true,
                fillColor: const Color(0xFFF9FAFB),

                contentPadding: const EdgeInsets.symmetric(vertical: 14),

                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),

                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFF6D28D9),
                    width: 1.3,
                  ),
                ),
              ),
            ),
          ),

          // EMPLOYEE COUNT
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const Text(
                  "Employees",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17133A),
                  ),
                ),

                const Spacer(),

                Text(
                  "${filteredEmployees.length} found",
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // EMPLOYEE LIST
          Expanded(
            child: filteredEmployees.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_search_rounded,
                          size: 42,
                          color: Color(0xFFD1D5DB),
                        ),

                        SizedBox(height: 10),

                        Text(
                          "No employees found",
                          style: TextStyle(
                            color: Color(0xFF8A8FA3),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,

                    physics: const BouncingScrollPhysics(),

                    itemCount: filteredEmployees.length,

                    itemBuilder: (context, index) {
                      final doc = filteredEmployees[index];

                      final data = doc.data() as Map<String, dynamic>;

                      final name = data['name']?.toString() ?? "Employee";

                      final department = data['department']?.toString() ?? "";

                      final isSelected = doc.id == widget.selectedUid;

                      return InkWell(
                        onTap: () {
                          Navigator.pop(context, doc.id);
                        },

                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),

                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),

                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFF0E9FF)
                                : Colors.white,

                            borderRadius: BorderRadius.circular(12),

                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF6D28D9)
                                  : const Color(0xFFF3F4F6),
                            ),
                          ),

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
                                  Icons.person_rounded,
                                  color: Color(0xFF6D28D9),
                                  size: 20,
                                ),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        color: Color(0xFF374151),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),

                                    if (department.isNotEmpty) ...[
                                      const SizedBox(height: 3),

                                      Text(
                                        department,
                                        style: const TextStyle(
                                          color: Color(0xFF9CA3AF),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.arrow_forward_ios_rounded,

                                color: isSelected
                                    ? const Color(0xFF6D28D9)
                                    : const Color(0xFFD1D5DB),

                                size: isSelected ? 19 : 14,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
