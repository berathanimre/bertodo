class MoodEntry {
  final int? id;
  final String moods; // Comma-separated string of selected moods
  final DateTime timestamp;
  final String? textEntry;

  MoodEntry({
    this.id,
    required this.moods,
    required this.timestamp,
    this.textEntry,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'moods': moods,
      'timestamp': timestamp.toIso8601String(),
      'textEntry': textEntry,
    };
  }

  factory MoodEntry.fromMap(Map<String, dynamic> map) {
    return MoodEntry(
      id: map['id'],
      moods: map['moods'],
      timestamp: DateTime.parse(map['timestamp']),
      textEntry: map['textEntry'],
    );
  }
}
