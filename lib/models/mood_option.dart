class MoodOption {
  final String name;
  final int colorValue; // Store color as int (ARGB)

  MoodOption({required this.name, required this.colorValue});

  Map<String, dynamic> toMap() {
    return {'name': name, 'colorValue': colorValue};
  }

  factory MoodOption.fromMap(Map<String, dynamic> map) {
    return MoodOption(name: map['name'], colorValue: map['colorValue']);
  }
}
