import 'package:bertodo/models/task_display_item.dart';
import 'package:bertodo/providers/task_provider.dart';
import 'package:bertodo/screens/todo/add_task_screen.dart';
import 'package:bertodo/screens/todo/reflection_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TaskProvider>(
        context,
        listen: false,
      ).loadTasks(DateTime.now());
    });
  }

  void _onTaskCompleted(TaskDisplayItem item) async {
    final provider = Provider.of<TaskProvider>(context, listen: false);
    if (item.taskType == TaskType.oneOff) {
      provider.completeOneOffTask(item.oneOffTask!);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReflectionScreen(taskItem: item)),
      );
    } else if (item.taskType == TaskType.recurring) {
      provider.completeRecurringTask(item.recurringTask!, item.displayDate);
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReflectionScreen(taskItem: item)),
      );
      if (!context.mounted) return;
      provider.loadTasks(provider.selectedDate);
    }
  }

  Color _getPriorityColor(String reminderTime, DateTime displayDate) {
    final now = DateTime.now();

    final timeParts = reminderTime.split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);

    final taskDateTime = DateTime(
      displayDate.year,
      displayDate.month,
      displayDate.day,
      hour,
      minute,
    );

    if (taskDateTime.isBefore(now)) {
      return Colors.red[400]!;
    }

    final diff = taskDateTime.difference(now);

    if (diff.inMinutes < 60) {
      return Colors.orange[800]!;
    }
    if (diff.inMinutes < 180) {
      return Colors.yellow[800]!;
    }

    return Colors.green[400]!;
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    String dateTitle;
    if (taskProvider.selectedDate.year == today.year &&
        taskProvider.selectedDate.month == today.month &&
        taskProvider.selectedDate.day == today.day) {
      dateTitle = 'Today';
    } else if (taskProvider.selectedDate.year == tomorrow.year &&
        taskProvider.selectedDate.month == tomorrow.month &&
        taskProvider.selectedDate.day == tomorrow.day) {
      dateTitle = 'Tomorrow';
    } else {
      dateTitle = DateFormat.MMMd().format(taskProvider.selectedDate);
    }

    final isToday =
        taskProvider.selectedDate.year == today.year &&
        taskProvider.selectedDate.month == today.month &&
        taskProvider.selectedDate.day == today.day;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              '$dateTitle Tasks',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            if (taskProvider.tasks.isNotEmpty) ...[
              Icon(
                Icons.task_alt,
                size: 16,
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[400]
                        : Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Text(
                '${taskProvider.tasks.where((t) => t.isCompleted).length}/${taskProvider.tasks.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[400]
                          : Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.grey[900]
                : Colors.white),
        foregroundColor:
            Theme.of(context).appBarTheme.foregroundColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.grey[800]),
        elevation: 0,
        actions: [
          if (!isToday)
            Container(
              margin: EdgeInsets.zero,
              child: TextButton.icon(
                onPressed: () => taskProvider.loadTasks(DateTime.now()),
                icon: const Icon(Icons.today, size: 18),
                label: const Text('Go Today'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.blue[300]
                          : Colors.blue[600],
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: taskProvider.selectedDate,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                taskProvider.loadTasks(date);
              }
            },
          ),
        ],
      ),
      body: taskProvider.tasks.isEmpty ? _buildEmptyState() : _buildTasksList(),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.blue[400]!, Colors.blue[600]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddTaskScreen()),
            ).then((result) {
              if (result != null) {
                taskProvider.loadTasks(result as DateTime);
              }
            });
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, size: 28),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[800]?.withOpacity(0.3)
                      : Colors.grey[100],
              borderRadius: BorderRadius.circular(60),
            ),
            child: Icon(
              Icons.task_alt,
              size: 60,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[600]
                      : Colors.grey[400],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No tasks for this day',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[300]
                      : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Add your first task to get started',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[400]
                      : Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksList() {
    final taskProvider = Provider.of<TaskProvider>(context);
    final completedTasks =
        taskProvider.tasks.where((t) => t.isCompleted).toList();
    final pendingTasks =
        taskProvider.tasks.where((t) => !t.isCompleted).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
      children: [
        if (pendingTasks.isNotEmpty) ...[
          Text(
            'Pending Tasks',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[300]
                      : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          ...pendingTasks.map((item) => _buildTaskCard(item)),
        ],

        if (completedTasks.isNotEmpty) ...[
          if (pendingTasks.isNotEmpty) const SizedBox(height: 16),
          Text(
            'Completed Tasks',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[300]
                      : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          ...completedTasks.map((item) => _buildTaskCard(item)),
        ],
      ],
    );
  }

  Widget _buildTaskCard(TaskDisplayItem item) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final priorityColor = _getPriorityColor(
      item.reminderTime,
      item.displayDate,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border:
              item.isCompleted
                  ? Border.all(
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.green[700]!.withOpacity(0.5)
                            : Colors.green[200]!,
                    width: 1,
                  )
                  : null,
          boxShadow: [
            BoxShadow(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.black.withOpacity(0.2)
                      : Colors.black.withOpacity(0.03),
              spreadRadius: 0,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap:
                item.taskType == TaskType.oneOff
                    ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddTaskScreen(taskItem: item),
                        ),
                      ).then((result) {
                        if (result != null) {
                          taskProvider.loadTasks(result as DateTime);
                        }
                      });
                    }
                    : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Checkbox
                  GestureDetector(
                    onTap:
                        item.isCompleted ? null : () => _onTaskCompleted(item),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color:
                            item.isCompleted
                                ? Colors.green[500]
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color:
                              item.isCompleted
                                  ? Colors.green[500]!
                                  : (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey[500]!
                                      : Colors.grey[400]!),
                          width: 2,
                        ),
                      ),
                      child:
                          item.isCompleted
                              ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 14,
                              )
                              : null,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Priority indicator
                  if (!item.isCompleted)
                    Container(
                      width: 3,
                      height: 32,
                      decoration: BoxDecoration(
                        color: priorityColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  if (!item.isCompleted) const SizedBox(width: 10),

                  // Task content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            decoration:
                                item.isCompleted
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                            color:
                                item.isCompleted
                                    ? (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[500]
                                        : Colors.grey[600])
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[200]
                                        : Colors.grey[800]),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_outlined,
                              size: 12,
                              color:
                                  item.isCompleted
                                      ? (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.grey[600]
                                          : Colors.grey[500])
                                      : priorityColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.reminderTime,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color:
                                    item.isCompleted
                                        ? (Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.grey[600]
                                            : Colors.grey[500])
                                        : priorityColor,
                              ),
                            ),
                            if (item.description?.isNotEmpty == true &&
                                !item.isCompleted) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '- ${item.description!}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.grey[400]
                                            : Colors.grey[600],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (item.taskType == TaskType.recurring) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.repeat_rounded,
                                size: 18,
                                color:
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[500]
                                        : Colors.grey[600],
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Action buttons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!item.isCompleted)
                        IconButton(
                          icon: const Icon(Icons.schedule_outlined, size: 18),
                          tooltip: 'Reschedule',
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder:
                                  (context) => AlertDialog(
                                    title: const Text('Reschedule Task'),
                                    content: const Text(
                                      'Move this task to tomorrow?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed:
                                            () => Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed:
                                            () => Navigator.pop(context, true),
                                        child: const Text('Reschedule'),
                                      ),
                                    ],
                                  ),
                            );

                            if (confirm == true) {
                              if (item.taskType == TaskType.recurring) {
                                await taskProvider
                                    .rescheduleRecurringTaskToTomorrow(
                                      item.recurringTask!,
                                      item.displayDate,
                                    );
                              } else {
                                final originalTask = item.oneOffTask!;
                                final tomorrow = DateTime(
                                  originalTask.dueDate.year,
                                  originalTask.dueDate.month,
                                  originalTask.dueDate.day,
                                ).add(const Duration(days: 1));

                                final updatedTask = originalTask.copyWith(
                                  dueDate: tomorrow,
                                );
                                await taskProvider.updateOneOffTask(
                                  updatedTask,
                                );
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${item.title} rescheduled for tomorrow',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                taskProvider.loadTasks(
                                  taskProvider.selectedDate,
                                );
                              }
                            }
                          },
                        ),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                        ),
                        padding: const EdgeInsets.all(4),
                        iconSize: 18,
                        onSelected: (choice) async {
                          if (choice == 'edit_reflection') {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ReflectionScreen(taskItem: item),
                              ),
                            );
                            if (context.mounted) {
                              taskProvider.loadTasks(taskProvider.selectedDate);
                            }
                          } else if (choice == 'delete_task') {
                            taskProvider.deleteTask(item, context);
                          }
                        },
                        itemBuilder:
                            (context) => [
                              const PopupMenuItem(
                                value: 'edit_reflection',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_note_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Reflection'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete_task',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
