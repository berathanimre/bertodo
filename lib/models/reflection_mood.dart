import 'package:flutter/material.dart';

class ReflectionMood {
  final String name;
  final Color color;

  ReflectionMood({required this.name, required this.color});

  Map<String, dynamic> toJson() => {
    'name': name,
    'color': color.value, // Store color as int value
  };

  factory ReflectionMood.fromJson(Map<String, dynamic> json) => ReflectionMood(
    name: json['name'],
    color: Color(json['color']), // Recreate Color from int value
  );

  ReflectionMood copyWith({String? name, Color? color}) {
    return ReflectionMood(name: name ?? this.name, color: color ?? this.color);
  }
}
