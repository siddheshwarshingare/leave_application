import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';
import 'admin_bottom_nav.dart';
import 'admin_notification_screen.dart';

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
    final String? selectedEmployee = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (dialogContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 18,
            right: 18,
            top: 20,
          ),
          child: SizedBox(
            height: MediaQuery.of(context).size.height / 1.5,
            child: _EmployeeSearchSheet(
              employees: employeeList,
              selectedUid: selectedUid,
            ),
          ),
        );
      },
    );

    if (!mounted || selectedEmployee == null || selectedEmployee.isEmpty)
      return;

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
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 3),
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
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
          "Manage Weekly Off",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where('role', isEqualTo: 'admin')
                .where('isRead', isEqualTo: false)
                .snapshots(),

            builder: (context, snapshot) {
              int count = snapshot.data?.docs.length ?? 0;

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: "Notifications",
                      icon: Container(
                        width: 35,
                        height: 35,

                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: Color(0xFFFFFFFF),
                          size: 25,
                        ),
                      ),

                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminNotificationScreen(),
                          ),
                        );

                        setState(() {});
                      },
                    ),

                    if (count > 0)
                      Positioned(
                        right: 2,
                        top: 0,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Text(
                            count > 99 ? "99+" : count.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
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
        ],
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
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    final sortedUsers = List<QueryDocumentSnapshot>.from(widget.employees);
    sortedUsers.sort((a, b) {
      final nameA =
          (a.data() as Map<String, dynamic>)['name']
              ?.toString()
              .toLowerCase() ??
          '';
      final nameB =
          (b.data() as Map<String, dynamic>)['name']
              ?.toString()
              .toLowerCase() ??
          '';
      return nameA.compareTo(nameB);
    });

    final filteredUsers = sortedUsers.where((user) {
      final data = user.data() as Map<String, dynamic>;
      final name = data['name']?.toString().toLowerCase() ?? '';
      return name.contains(searchText.toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Select Employee",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF17133A),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // SEARCH FIELD
        TextField(
          autofocus: true,
          onChanged: (value) {
            setState(() {
              searchText = value;
            });
          },
          decoration: InputDecoration(
            hintText: "Search employee...",
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Color(0xFF6D28D9),
            ),
            suffixIcon: searchText.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        searchText = '';
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFFF8F7FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2D9F3),
                width: 1.2,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE2D9F3),
                width: 1.2,
              ),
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

        // EMPLOYEE LIST
        Expanded(
          child: filteredUsers.isEmpty
              ? const Center(
                  child: Text(
                    "No employee found",
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                )
              : ListView.separated(
                  itemCount: filteredUsers.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    final String uid = user.id;
                    final data = user.data() as Map<String, dynamic>;
                    final String name = data['name']?.toString() ?? "Employee";
                    final bool isSelected = widget.selectedUid == uid;

                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFF0E9FF),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : "?",
                            style: const TextStyle(
                              color: Color(0xFF6D28D9),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF17133A),
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: Color(0xFF6D28D9),
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(context, uid);
                        },
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
