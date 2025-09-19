class RecurringTask {
  final int? id;
  final String title;
  final String? description;
  final String reminderTime;
  final DateTime startDate;
  final String recurrenceType; // e.g., 'daily', 'weekly'
  final String?
  recurrenceValue; // e.g., '1,3,5' for weekly, '15' for monthly, '06-20' for yearly
  final int? notificationId; // Add this field

  RecurringTask({
    this.id,
    required this.title,
    this.description,
    required this.reminderTime,
    required this.startDate,
    required this.recurrenceType,
    this.recurrenceValue,
    this.notificationId, // Add this parameter
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'reminder_time': reminderTime,
    'start_date': startDate.toIso8601String(),
    'recurrence_type': recurrenceType,
    'recurrence_value': recurrenceValue,
    'notification_id': notificationId, // Add this line
  };

  factory RecurringTask.fromMap(Map<String, dynamic> map) => RecurringTask(
    id: map['id'],
    title: map['title'],
    description: map['description'],
    reminderTime: map['reminder_time'],
    startDate: DateTime.parse(map['start_date']),
    recurrenceType: map['recurrence_type'],
    recurrenceValue: map['recurrence_value'] as String?, // Cast to String?
    notificationId: map['notification_id'], // Add this line
  );

  RecurringTask copyWith({
    int? id,
    String? title,
    String? description,
    String? reminderTime,
    DateTime? startDate,
    String? recurrenceType,
    String? recurrenceValue, // Change type to String?
    int? notificationId, // Add this parameter
  }) {
    return RecurringTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      reminderTime: reminderTime ?? this.reminderTime,
      startDate: startDate ?? this.startDate,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceValue: recurrenceValue ?? this.recurrenceValue,
      notificationId: notificationId ?? this.notificationId, // Add this line
    );
  }
}
