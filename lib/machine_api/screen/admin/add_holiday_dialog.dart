import 'package:flutter/material.dart';
import 'package:leave_application/services/holiday_service.dart';

class AddHolidayBottomSheet extends StatefulWidget {
  const AddHolidayBottomSheet({super.key});

  @override
  State<AddHolidayBottomSheet> createState() => _AddHolidayBottomSheetState();
}

class _AddHolidayBottomSheetState extends State<AddHolidayBottomSheet> {
  final HolidayService _holidayService = HolidayService();

  final TextEditingController nameController = TextEditingController();

  final TextEditingController detailsController = TextEditingController();

  DateTime? selectedDate;
  bool saving = false;
  String? errorMessage;

  @override
  void dispose() {
    nameController.dispose();
    detailsController.dispose();
    super.dispose();
  }

  // Select Holiday Date
  Future<void> selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2026),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
        errorMessage = null;
      });
    }
  }

  // Friendly Error Messages
  String getFriendlyError(Object error) {
    final message = error.toString();

    if (message.contains('Holiday already exists')) {
      return 'Holiday already exists for this date. Please select another date.';
    }

    if (message.contains('permission-denied')) {
      return 'You do not have permission to add this holiday.';
    }

    if (message.contains('unavailable')) {
      return 'Unable to connect to the server. Please try again.';
    }

    return 'Unable to add holiday. Please try again.';
  }

  // Submit Holiday
  Future<void> submitHoliday() async {
    if (nameController.text.trim().isEmpty) {
      setState(() {
        errorMessage = 'Please enter the holiday name.';
      });
      return;
    }

    if (selectedDate == null) {
      setState(() {
        errorMessage = 'Please select the holiday date.';
      });
      return;
    }

    setState(() {
      saving = true;
      errorMessage = null;
    });

    try {
      await _holidayService.addHoliday(
        date: selectedDate!,
        holidayName: nameController.text.trim(),
        details: detailsController.text.trim(),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = getFriendlyError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,

      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),

          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // Drag Indicator
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Header
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add New Holiday',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF142744),
                          ),
                        ),
                      ),

                      IconButton(
                        onPressed: saving ? null : () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Holiday Name
                  TextField(
                    controller: nameController,
                    enabled: !saving,
                    onChanged: (_) {
                      if (errorMessage != null) {
                        setState(() {
                          errorMessage = null;
                        });
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Holiday Name',
                      hintText: 'Enter holiday name',
                      prefixIcon: Icon(Icons.event),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Holiday Date
                  InkWell(
                    onTap: saving ? null : selectDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Holiday Date',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_month),
                      ),
                      child: Text(
                        selectedDate == null
                            ? 'Select Date'
                            : '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}',
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Holiday Details
                  TextField(
                    controller: detailsController,
                    enabled: !saving,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Holiday Details',
                      hintText: 'Enter holiday information...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),

                  // Error Message
                  if (errorMessage != null) ...[
                    const SizedBox(height: 15),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),

                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: Colors.red.shade700,
                            size: 20,
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: TextStyle(
                                color: Colors.red.shade800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving ? null : submitHoliday,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF142744),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: saving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Submit'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
