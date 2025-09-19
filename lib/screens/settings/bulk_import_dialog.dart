import 'package:bertodo/providers/task_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BulkImportDialog extends StatefulWidget {
  const BulkImportDialog({super.key});

  @override
  State<BulkImportDialog> createState() => _BulkImportDialogState();
}

class _BulkImportDialogState extends State<BulkImportDialog> {
  final TextEditingController _controller = TextEditingController();

  final String _hintText =
      'Enter tasks separated by semicolons. Each line is one task.\nFormat: Title;Description (optional);DueDate (YYYY-MM-DD);ReminderTime (HH:MM);RecurrenceType (none/daily/weekly/monthly/yearly);RecurrenceValue (optional)\nExample: Buy groceries;;2025-12-25;10:00;none\nExample: Daily Standup;;2025-08-26;10:00;daily;\nExample: Workout;;2025-09-01;18:00;weekly;1,3,5';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _importTasks() async {
    final rawData = _controller.text.trim();
    if (rawData.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter data to import.')),
        );
      }
      return;
    }

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    String resultMessage;
    try {
      resultMessage = await taskProvider.bulkImportTasks(rawData);
    } catch (e) {
      resultMessage = 'An unexpected error occurred: ${e.toString()}';
    }

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(resultMessage)));
      Navigator.pop(context); // Close the dialog
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bulk Import Tasks'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              maxLines: 10,
              decoration: InputDecoration(
                hintText: _hintText,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context); // Close the dialog
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _importTasks, child: const Text('Import')),
      ],
    );
  }
}
