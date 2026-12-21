// ============================================================
// TO ADMIN SELECTION DIALOG
// ============================================================
import 'package:flutter/material.dart';

class ToAdminSelectionDialog extends StatefulWidget {
  final List<Map<String, String>> admins;
  final Set<String> initialSelection;

  const ToAdminSelectionDialog({
    super.key,
    required this.admins,
    required this.initialSelection,
  });

  @override
  State<ToAdminSelectionDialog> createState() => _ToAdminSelectionDialogState();
}

class _ToAdminSelectionDialogState extends State<ToAdminSelectionDialog> {
  final TextEditingController searchController = TextEditingController();

  late Set<String> selectedEmails;

  List<Map<String, String>> filteredAdmins = [];

  @override
  void initState() {
    super.initState();

    // Copy existing selections
    selectedEmails = Set<String>.from(widget.initialSelection);

    // Initially show all admins
    filteredAdmins = List<Map<String, String>>.from(widget.admins);

    searchController.addListener(_searchAdmins);
  }

  @override
  void dispose() {
    searchController.removeListener(_searchAdmins);
    searchController.dispose();
    super.dispose();
  }

  // ==========================================================
  // TOGGLE ADMIN
  // ==========================================================

  void _toggleAdmin(String email, bool checked) {
    if (!mounted) return;

    setState(() {
      if (checked) {
        selectedEmails.add(email);
      } else {
        selectedEmails.remove(email);
      }
    });

    debugPrint("DIALOG SELECTED ADMINS = $selectedEmails");
  }

  // ==========================================================
  // SEARCH
  // ==========================================================

  void _searchAdmins() {
    final String search = searchController.text.trim().toLowerCase();

    if (!mounted) return;

    setState(() {
      if (search.isEmpty) {
        filteredAdmins = List<Map<String, String>>.from(widget.admins);
        return;
      }

      filteredAdmins = widget.admins.where((admin) {
        final String name = admin['name']?.toLowerCase() ?? '';
        final String email = admin['email']?.toLowerCase() ?? '';

        return name.contains(search) || email.contains(search);
      }).toList();
    });
  }

  // ==========================================================
  // CLEAR SEARCH
  // ==========================================================

  void _clearSearch() {
    searchController.clear();
  }

  // ==========================================================
  // CANCEL
  // ==========================================================

  void _cancel() {
    FocusManager.instance.primaryFocus?.unfocus();

    Navigator.of(context).pop();
  }

  // ==========================================================
  // DONE
  // ==========================================================

  void _done() {
    if (selectedEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select at least one admin")),
      );

      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    final Set<String> result = Set<String>.from(selectedEmails);

    debugPrint("RETURNING ADMINS = $result");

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

            // ========================================================
            // TITLE
            // ========================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "Select To Admins",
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
                      "${selectedEmails.length} selected",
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

            // ====================================================
            // SEARCH
            // ====================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: "Search admin name or email",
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

            // ====================================================
            // SELECTED INFO
            // ====================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  selectedEmails.isEmpty
                      ? "No admins selected"
                      : "${selectedEmails.length} admin(s) selected",
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ====================================================
            // ADMIN LIST
            // ====================================================
            Expanded(
              child: filteredAdmins.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.admin_panel_settings_rounded,
                            size: 45,
                            color: Color(0xFFCBD5E1),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "No admins found",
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

                      itemCount: filteredAdmins.length,

                      separatorBuilder: (_, _) {
                        return const Divider(height: 1);
                      },

                      itemBuilder: (context, index) {
                        final Map<String, String> admin = filteredAdmins[index];

                        final String name = admin['name'] ?? '';
                        final String email = admin['email'] ?? '';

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
                            _toggleAdmin(email, value ?? false);
                          },
                        );
                      },
                    ),
            ),

            // ========================================================
            // ACTIONS
            // ========================================================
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
