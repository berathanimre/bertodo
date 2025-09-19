class TaskCompletion {
  final int? id;
  final int recurringTaskId;
  final DateTime completionDate;
  final String? reflection;

  TaskCompletion({
    this.id,
    required this.recurringTaskId,
    required this.completionDate,
    this.reflection,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'recurring_task_id': recurringTaskId,
    'completion_date': completionDate.toIso8601String(),
    'reflection': reflection,
  };

  factory TaskCompletion.fromMap(Map<String, dynamic> map) => TaskCompletion(
    id: map['id'],
    recurringTaskId: map['recurring_task_id'],
    completionDate: DateTime.parse(map['completion_date']),
    reflection: map['reflection'],
  );

  TaskCompletion copyWith({
    int? id,
    int? recurringTaskId,
    DateTime? completionDate,
    String? reflection,
  }) {
    return TaskCompletion(
      id: id ?? this.id,
      recurringTaskId: recurringTaskId ?? this.recurringTaskId,
      completionDate: completionDate ?? this.completionDate,
      reflection: reflection ?? this.reflection,
    );
  }
}
