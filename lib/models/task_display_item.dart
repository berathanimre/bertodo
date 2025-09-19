import 'package:bertodo/models/recurring_task.dart';
import 'package:bertodo/models/task.dart';

enum TaskType { oneOff, recurring }

class TaskDisplayItem {
  final String id; // Use a unique string ID for the list
  final String title;
  final String? description;
  final String reminderTime;
  final bool isCompleted;
  final TaskType taskType;

  // Store the original object for actions
  final Task? oneOffTask;
  final RecurringTask? recurringTask;
  final DateTime displayDate;

  TaskDisplayItem({
    required this.id,
    required this.title,
    this.description,
    required this.reminderTime,
    required this.isCompleted,
    required this.taskType,
    this.oneOffTask,
    this.recurringTask,
    required this.displayDate,
  });
}
