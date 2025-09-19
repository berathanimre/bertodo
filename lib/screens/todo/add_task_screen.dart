import 'package:bertodo/models/recurring_task.dart';
import 'package:bertodo/models/task.dart';
import 'package:bertodo/models/task_display_item.dart';
import 'package:bertodo/providers/task_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AddTaskScreen extends StatefulWidget {
  final TaskDisplayItem? taskItem;

  const AddTaskScreen({super.key, this.taskItem});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _reminderTime = TimeOfDay.now();
  String _recurrenceType = 'none';
  List<int> _selectedWeekdays = [];
  int? _selectedMonthDay;
  String? _selectedYearlyDate;

  bool _isTitleEmpty = false;
  bool _isLoading = false;
  bool _isEditingRecurringTask = false;

  Task? _originalOneOffTask;
  RecurringTask? _originalRecurringTask;

  final List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  final List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.taskItem != null) {
      _titleController.text = widget.taskItem!.title;
      _descriptionController.text = widget.taskItem!.description ?? '';
      _selectedDate = widget.taskItem!.displayDate;
      final timeParts = widget.taskItem!.reminderTime.split(':');
      _reminderTime = TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      );

      if (widget.taskItem!.taskType == TaskType.oneOff) {
        _originalOneOffTask = widget.taskItem!.oneOffTask!;
        _recurrenceType = 'none';
      } else if (widget.taskItem!.taskType == TaskType.recurring) {
        _originalRecurringTask = widget.taskItem!.recurringTask!;
        _recurrenceType = _originalRecurringTask!.recurrenceType;
        _isEditingRecurringTask = true;

        if (_originalRecurringTask!.recurrenceValue != null) {
          if (_recurrenceType == 'weekly') {
            _selectedWeekdays =
                _originalRecurringTask!.recurrenceValue!
                    .split(',')
                    .map(int.parse)
                    .toList();
          } else if (_recurrenceType == 'monthly') {
            _selectedMonthDay = int.tryParse(
              _originalRecurringTask!.recurrenceValue!,
            );
          } else if (_recurrenceType == 'yearly') {
            _selectedYearlyDate = _originalRecurringTask!.recurrenceValue!;
          }
        }
      }
    }

    _titleController.addListener(() {
      setState(() {
        _isTitleEmpty = _titleController.text.isEmpty;
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    if (_titleController.text.isEmpty) {
      setState(() => _isTitleEmpty = true);
      return;
    }

    setState(() => _isLoading = true);

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    try {
      if (_recurrenceType == 'none') {
        final oneOffTask = Task(
          id: _originalOneOffTask?.id,
          title: _titleController.text,
          description: _descriptionController.text,
          dueDate: _selectedDate,
          reminderTime:
              '${_reminderTime.hour}:${_reminderTime.minute.toString().padLeft(2, '0')}',
          isCompleted: _originalOneOffTask?.isCompleted ?? false,
          notificationId: _originalOneOffTask?.notificationId,
          createdAt: _originalOneOffTask?.createdAt ?? DateTime.now(),
        );

        if (_originalOneOffTask == null) {
          await taskProvider.addOneOffTask(oneOffTask);
        } else {
          await taskProvider.updateOneOffTask(oneOffTask);
        }
      } else {
        String? recurrenceValue;
        if (_recurrenceType == 'weekly') {
          recurrenceValue = _selectedWeekdays.join(',');
        } else if (_recurrenceType == 'monthly') {
          recurrenceValue = _selectedMonthDay?.toString();
        } else if (_recurrenceType == 'yearly') {
          recurrenceValue = _selectedYearlyDate;
        }

        final recurringTask = RecurringTask(
          id: _originalRecurringTask?.id,
          title: _titleController.text,
          description: _descriptionController.text,
          reminderTime:
              '${_reminderTime.hour}:${_reminderTime.minute.toString().padLeft(2, '0')}',
          startDate: _selectedDate,
          recurrenceType: _recurrenceType,
          recurrenceValue: recurrenceValue,
        );

        if (_originalRecurringTask == null) {
          await taskProvider.addRecurringTask(recurringTask);
        } else {
          await taskProvider.updateRecurringTask(recurringTask);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.taskItem == null
                  ? 'Task created successfully!'
                  : 'Task updated successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, _selectedDate);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving task: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.taskItem == null ? 'New Task' : 'Edit Task',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isLoading ? null : _saveTask,
            icon:
                _isLoading
                    ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.blue[300]!
                              : Colors.blue[600]!,
                        ),
                      ),
                    )
                    : const Icon(Icons.check_rounded, size: 18),
            label: Text(_isLoading ? 'Saving...' : 'Save'),
            style: TextButton.styleFrom(
              foregroundColor:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.blue[300]
                      : Colors.blue[600],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic info
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Task Title *',
                errorText: _isTitleEmpty ? 'Required' : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]?.withOpacity(0.3)
                        : Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]?.withOpacity(0.3)
                        : Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 16),

            // Date & Time (compact row)
            Row(
              children: [
                if (_recurrenceType == 'none')
                  Expanded(
                    child: _buildCompactTile(
                      title: 'Date',
                      subtitle: DateFormat.MMMd().format(_selectedDate),
                      icon: Icons.calendar_today,
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 5),
                          ),
                        );
                        if (date != null) {
                          setState(() => _selectedDate = date);
                        }
                      },
                    ),
                  ),
                if (_recurrenceType == 'none') const SizedBox(width: 8),
                Expanded(
                  child: _buildCompactTile(
                    title: 'Time',
                    subtitle: _reminderTime.format(context),
                    icon: Icons.access_time,
                    onTap: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: _reminderTime,
                      );
                      if (time != null) {
                        setState(() => _reminderTime = time);
                      }
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Repeat dropdown
            DropdownButtonFormField<String>(
              value: _recurrenceType,
              decoration: InputDecoration(
                labelText: 'Repeat',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]?.withOpacity(0.3)
                        : Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'none', child: Text('One-time')),
                DropdownMenuItem(value: 'daily', child: Text('Daily')),
                DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
              ],
              onChanged:
                  _isEditingRecurringTask
                      ? null
                      : (value) {
                        if (value != null) {
                          setState(() {
                            _recurrenceType = value;
                            _selectedWeekdays = [];
                            _selectedMonthDay = null;
                            _selectedYearlyDate = null;
                          });
                        }
                      },
            ),

            // Recurrence options
            if (_recurrenceType == 'weekly') ...[
              const SizedBox(height: 12),
              Text(
                'Select Days:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[300]
                          : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(7, (index) {
                  final weekday = index + 1;
                  final isSelected = _selectedWeekdays.contains(weekday);
                  return FilterChip(
                    label: Text(
                      _weekdays[index],
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedWeekdays.add(weekday);
                        } else {
                          _selectedWeekdays.remove(weekday);
                        }
                      });
                    },
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  );
                }),
              ),
            ],

            if (_recurrenceType == 'monthly') ...[
              const SizedBox(height: 12),
              TextField(
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Day of month (1-31)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[800]?.withOpacity(0.3)
                          : Colors.grey[50],
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                controller: TextEditingController(
                  text: _selectedMonthDay?.toString(),
                ),
                onChanged: (value) {
                  _selectedMonthDay = int.tryParse(value);
                },
              ),
            ],

            if (_recurrenceType == 'yearly') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value:
                          _selectedYearlyDate != null &&
                                  _selectedYearlyDate!.contains('-')
                              ? _selectedYearlyDate!.split('-')[0]
                              : null,
                      decoration: InputDecoration(
                        labelText: 'Month',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey[800]?.withOpacity(0.3)
                                : Colors.grey[50],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: List.generate(12, (index) {
                        return DropdownMenuItem(
                          value: (index + 1).toString().padLeft(2, '0'),
                          child: Text(_months[index]),
                        );
                      }),
                      onChanged: (value) {
                        setState(() {
                          final currentDay =
                              _selectedYearlyDate != null &&
                                      _selectedYearlyDate!.contains('-')
                                  ? _selectedYearlyDate!.split('-')[1]
                                  : '';
                          _selectedYearlyDate = '${value ?? '01'}-$currentDay';
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Day',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey[800]?.withOpacity(0.3)
                                : Colors.grey[50],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      controller: TextEditingController(
                        text:
                            _selectedYearlyDate != null &&
                                    _selectedYearlyDate!.contains('-')
                                ? _selectedYearlyDate!.split('-')[1]
                                : '',
                      ),
                      onChanged: (value) {
                        final currentMonth =
                            _selectedYearlyDate != null &&
                                    _selectedYearlyDate!.contains('-')
                                ? _selectedYearlyDate!.split('-')[0]
                                : '';
                        _selectedYearlyDate = '$currentMonth-$value';
                      },
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[700]!
                      : Colors.grey[300]!,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[200]
                          : Colors.grey[800],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
