import 'package:flutter/material.dart';
import 'package:leave_application/screens/holiday_service.dart';

class AddHolidayDialog extends StatefulWidget {
  const AddHolidayDialog({super.key});

  @override
  State<AddHolidayDialog> createState() => _AddHolidayDialogState();
}

class _AddHolidayDialogState extends State<AddHolidayDialog> {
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
    return AlertDialog(
      title: const Text('Add New Holiday'),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              onChanged: (_) {
                if (errorMessage != null) {
                  setState(() => errorMessage = null);
                }
              },
              decoration: const InputDecoration(
                labelText: 'Holiday Name',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            InkWell(
              onTap: saving ? null : selectDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Holiday Date',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_month),
                ),
                child: Text(
                  selectedDate == null
                      ? 'Select Date'
                      : '${selectedDate!.day.toString().padLeft(2, '0')}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.year}',
                ),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: detailsController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Holiday Details',
                hintText: 'Enter holiday information...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),

            // Error message inside alert only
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
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: saving ? null : submitHoliday,
          child: saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Submit'),
        ),
      ],
    );
  }
}
