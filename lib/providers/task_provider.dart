import 'package:bertodo/models/recurring_task.dart';
import 'package:bertodo/models/task.dart';
import 'package:bertodo/models/task_completion.dart';
import 'package:bertodo/models/task_display_item.dart';
import 'package:bertodo/services/database_service.dart';
import 'package:bertodo/services/notification_service.dart';
import 'package:flutter/material.dart';

class TaskProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final NotificationService _notificationService = NotificationService();

  List<TaskDisplayItem> _tasks = [];
  DateTime _selectedDate = DateTime.now();

  List<TaskDisplayItem> get tasks => _tasks;
  DateTime get selectedDate => _selectedDate;

  Future<void> loadTasks(DateTime date) async {
    _selectedDate = date;
    final List<TaskDisplayItem> loadedTasks = [];

    // 1. Load one-off tasks
    final oneOffTasks = await _dbService.getOneOffTasksByDate(date);
    for (final task in oneOffTasks) {
      loadedTasks.add(
        TaskDisplayItem(
          id: 'oneOff_${task.id}',
          title: task.title,
          description: task.description,
          reminderTime: task.reminderTime,
          isCompleted: task.isCompleted,
          taskType: TaskType.oneOff,
          oneOffTask: task,
          displayDate: task.dueDate,
        ),
      );
    }

    // 2. Load recurring tasks
    final recurringTasks = await _dbService.getActiveRecurringTasks(date);
    for (final task in recurringTasks) {
      // Check if this task should appear today
      if (_isTaskScheduledForDate(task, date)) {
        final completions = await _dbService.getTaskCompletionsForDate(
          task.id!,
          date,
        );
        loadedTasks.add(
          TaskDisplayItem(
            id: 'recurring_${task.id}',
            title: task.title,
            description: task.description,
            reminderTime: task.reminderTime,
            isCompleted: completions.isNotEmpty,
            taskType: TaskType.recurring,
            recurringTask: task,
            displayDate: date, // The date we are viewing
          ),
        );
      }
    }

    // 3. Sort tasks by reminder time
    loadedTasks.sort((a, b) => a.reminderTime.compareTo(b.reminderTime));

    _tasks = loadedTasks;
    notifyListeners();
  }

  bool _isTaskScheduledForDate(RecurringTask task, DateTime date) {
    if (date.isBefore(task.startDate)) return false;

    switch (task.recurrenceType) {
      case 'daily':
        return true;
      case 'weekly':
        // recurrenceValue stores comma-separated weekdays (1=Monday, 7=Sunday)
        if (task.recurrenceValue == null) return false;
        final weekdays =
            task.recurrenceValue!.split(',').map(int.parse).toList();
        return weekdays.contains(date.weekday);
      case 'monthly':
        // recurrenceValue stores day of the month
        if (task.recurrenceValue == null) return false;
        return date.day == int.parse(task.recurrenceValue!);
      case 'yearly':
        // recurrenceValue stores MM-DD
        if (task.recurrenceValue == null) return false;
        final parts = task.recurrenceValue!.split('-');
        if (parts.length != 2) return false;
        final month = int.parse(parts[0]);
        final day = int.parse(parts[1]);
        return date.month == month && date.day == day;
      default:
        return false;
    }
  }

  Future<void> addOneOffTask(Task task) async {
    final id = await _dbService.insertOneOffTask(task);
    final notificationId = id % 1000000;
    await _notificationService.scheduleTaskNotification(
      task.copyWith(id: id),
      notificationId,
    );
    await _dbService.updateOneOffTask(
      task.copyWith(id: id, notificationId: notificationId),
    );
    await loadTasks(task.dueDate);
  }

  Future<void> updateOneOffTask(Task task) async {
    if (task.notificationId != null) {
      await _notificationService.cancelNotification(task.notificationId!);
    }
    await _dbService.updateOneOffTask(task);
    // Re-schedule notification if reminder time or due date changed
    if (!task.isCompleted) {
      final notificationId = task.id! % 1000000;
      await _notificationService.scheduleTaskNotification(task, notificationId);
    }
    await loadTasks(task.dueDate);
  }

  Future<void> addRecurringTask(RecurringTask task) async {
    final id = await _dbService.insertRecurringTask(task);
    final notificationId =
        id % 1000000 +
        2000; // Use a different range for recurring task notifications
    await _notificationService.scheduleRecurringTaskNotification(
      task.copyWith(id: id),
      notificationId,
      fromDate: task.startDate,
    );
    await loadTasks(_selectedDate);
  }

  Future<void> updateRecurringTask(RecurringTask task) async {
    await _dbService.updateRecurringTask(task);
    // Re-schedule notification if reminder time or recurrence changed
    final notificationId = task.id! % 1000000 + 2000;
    await _notificationService.cancelNotification(notificationId);
    await _notificationService.scheduleRecurringTaskNotification(
      task,
      notificationId,
      fromDate: task.startDate,
    );
    await loadTasks(_selectedDate);
  }

  Future<void> completeOneOffTask(Task task) async {
    if (task.notificationId != null) {
      await _notificationService.cancelNotification(task.notificationId!);
    }
    await _dbService.updateOneOffTask(task.copyWith(isCompleted: true));
    await loadTasks(task.dueDate);
  }

  Future<void> completeRecurringTask(
    RecurringTask task,
    DateTime completionDate,
  ) async {
    final completion = TaskCompletion(
      recurringTaskId: task.id!,
      completionDate: completionDate,
      reflection: null,
    );
    await _dbService.insertTaskCompletion(completion);

    // Schedule the next notification
    final notificationId =
        task.id! % 1000000 + 2000; // Use the same ID for the series
    await _notificationService.cancelNotification(
      notificationId,
    ); // Cancel current notification
    await _notificationService.scheduleRecurringTaskNotification(
      task,
      notificationId,
      fromDate: completionDate.add(const Duration(days: 1)),
    ); // Schedule for next day

    await loadTasks(completionDate);
  }

  Future<void> deleteTask(
    TaskDisplayItem taskItem,
    BuildContext context,
  ) async {
    if (taskItem.taskType == TaskType.oneOff) {
      final task = taskItem.oneOffTask!;
      if (task.notificationId != null) {
        await _notificationService.cancelNotification(task.notificationId!);
      }
      await _dbService.deleteOneOffTask(task.id!);
    } else if (taskItem.taskType == TaskType.recurring) {
      final recurringTask = taskItem.recurringTask!;
      final confirm = await showDialog<bool>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Delete Recurring Task'),
              content: const Text(
                'Do you want to delete the entire series of this recurring task?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete Series'),
                ),
              ],
            ),
      );

      if (confirm == true) {
        final notificationId = recurringTask.id! % 1000000 + 2000;
        await _notificationService.cancelNotification(notificationId);
        await _dbService.deleteRecurringTaskSeries(recurringTask.id!);
      }
    }
    await loadTasks(_selectedDate);
  }

  Future<void> rescheduleRecurringTaskToTomorrow(
    RecurringTask recurringTask,
    DateTime displayDate,
  ) async {
    final newOneOffTask = Task(
      title: recurringTask.title,
      description: recurringTask.description,
      dueDate: displayDate.add(const Duration(days: 1)),
      reminderTime: recurringTask.reminderTime,
      isCompleted: false,
      createdAt: DateTime.now(),
    );
    await addOneOffTask(newOneOffTask);
  }

  Future<String> bulkImportTasks(String rawData) async {
    final lines =
        rawData.split('\n').where((line) => line.trim().isNotEmpty).toList();
    int successCount = 0;
    int errorCount = 0;
    List<String> errors = [];

    for (int i = 0; i < lines.length; i++) {
      try {
        final parts = lines[i].split(';');
        if (parts.isEmpty || parts[0].trim().isEmpty) {
          errorCount++;
          errors.add('Line ${i + 1}: Empty title');
          continue;
        }

        // Parse task data
        final title = parts[0].trim();
        final description = parts.length > 1 ? parts[1].trim() : '';

        // Parse due date (default to today if not provided or invalid)
        DateTime dueDate = DateTime.now();
        if (parts.length > 2 && parts[2].trim().isNotEmpty) {
          try {
            final dateParts = parts[2].trim().split('-');
            if (dateParts.length == 3) {
              dueDate = DateTime(
                int.parse(dateParts[0]),
                int.parse(dateParts[1]),
                int.parse(dateParts[2]),
              );
            }
          } catch (e) {
            // Use default date if parsing fails
          }
        }

        // Parse reminder time (default to 09:00 if not provided or invalid)
        String reminderTime = '09:00';
        if (parts.length > 3 && parts[3].trim().isNotEmpty) {
          final timeStr = parts[3].trim();
          // Validate time format (HH:MM)
          final timeRegex = RegExp(r'^\d{1,2}:\d{2}');
          if (timeRegex.hasMatch(timeStr)) {
            final timeParts = timeStr.split(':');
            final hour = int.tryParse(timeParts[0]);
            final minute = int.tryParse(timeParts[1]);
            if (hour != null &&
                minute != null &&
                hour >= 0 &&
                hour <= 23 &&
                minute >= 0 &&
                minute <= 59) {
              reminderTime =
                  '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
            }
          }
        }

        // Parse recurrence type from the 5th part
        String recurrenceType = 'none'; // Default to 'none'
        if (parts.length > 4 && parts[4].trim().isNotEmpty) {
          final parsedRecurrenceType = parts[4].trim().toLowerCase();
          if ([
            'none',
            'daily',
            'weekly',
            'monthly',
            'yearly',
          ].contains(parsedRecurrenceType)) {
            recurrenceType = parsedRecurrenceType;
          }
        }

        // Parse recurrence value from the 6th part if available
        String? recurrenceValue;
        if (parts.length > 5 && parts[5].trim().isNotEmpty) {
          recurrenceValue = parts[5].trim();
        }

        // Create and add task based on recurrence type
        if (recurrenceType == 'none') {
          // Create one-off task
          final task = Task(
            title: title,
            description: description,
            dueDate: dueDate,
            reminderTime: reminderTime,
            isCompleted: false,
            createdAt: DateTime.now(),
          );
          await addOneOffTask(task);
        } else {
          // Create recurring task
          final recurringTask = RecurringTask(
            title: title,
            description: description,
            startDate: dueDate,
            reminderTime: reminderTime,
            recurrenceType: recurrenceType,
            recurrenceValue: recurrenceValue,
          );
          await addRecurringTask(recurringTask);
        }

        successCount++;
      } catch (e) {
        errorCount++;
        errors.add('Line ${i + 1}: ${e.toString()}');
      }
    }

    // Reload tasks for the current selected date
    await loadTasks(_selectedDate);

    // Return result message
    String resultMessage =
        'Import completed: $successCount tasks imported successfully';
    if (errorCount > 0) {
      resultMessage += ', $errorCount errors occurred';
      if (errors.length <= 3) {
        resultMessage += ':\n${errors.join('\n')}';
      } else {
        resultMessage +=
            ':\n${errors.take(3).join('\n')}\n...and ${errors.length - 3} more errors';
      }
    }

    return resultMessage;
  }
}
