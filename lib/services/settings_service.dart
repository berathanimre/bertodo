import 'package:flutter/material.dart';
import 'package:bertodo/models/reflection_mood.dart';
import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bertodo/services/database_service.dart';

import 'package:path/path.dart';

class SettingsService {
  static const _soundKey = 'notification_sound';
  static const _vibrationKey = 'notification_vibration';
  static const _snoozeKey = 'snooze_duration';
  static const _themeKey = 'theme_mode';
  static const _backupKey = 'backup_frequency';
  static const _cloudSyncKey = 'cloud_sync_enabled';
  static const _soundNameKey = 'notification_sound_name';
  static const _reflectionMoodsKey = 'reflection_moods';

  Future<void> saveSetting(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    }
  }

  Future<List<ReflectionMood>> getReflectionMoods() async {
    final prefs = await SharedPreferences.getInstance();
    final String? moodsJson = prefs.getString(_reflectionMoodsKey);
    if (moodsJson == null) {
      // Initialize with default moods if none exist
      return [
        ReflectionMood(name: 'Productive', color: Colors.blue),
        ReflectionMood(name: 'Focused', color: Colors.green),
        ReflectionMood(name: 'Distracted', color: Colors.orange),
      ];
    }
    final List<dynamic> decodedList = jsonDecode(moodsJson);
    return decodedList.map((json) => ReflectionMood.fromJson(json)).toList();
  }

  Future<void> saveReflectionMoods(List<ReflectionMood> moods) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = jsonEncode(
      moods.map((mood) => mood.toJson()).toList(),
    );
    await prefs.setString(_reflectionMoodsKey, encodedList);
  }

  Future<bool> getNotificationSound() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundKey) ?? true;
  }

  Future<String> getNotificationSoundName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_soundNameKey) ?? 'default';
  }

  Future<bool> getNotificationVibration() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_vibrationKey) ?? true;
  }

  Future<int> getSnoozeDuration() async {
    final prefs = await SharedPreferences.getInstance();
    return int.parse(prefs.getString(_snoozeKey) ?? '10');
  }

  Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'light';
  }

  Future<String> getBackupFrequency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_backupKey) ?? 'none';
  }

  Future<bool> getCloudSyncEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_cloudSyncKey) ?? false;
  }

  Future<void> exportData(DatabaseService dbService) async {
    final data = await dbService.exportData();
    final dir = await getApplicationDocumentsDirectory();
    final file = File(join(dir.path, 'todo_backup.json'));
    await file.writeAsString(jsonEncode(data));
  }

  Future<void> importData(DatabaseService dbService) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(join(dir.path, 'todo_backup.json'));
    if (await file.exists()) {
      final data = jsonDecode(await file.readAsString());
      await dbService.importData(data);
    }
  }

  Future<void> clearData(DatabaseService dbService) async {
    await dbService.clearData();
  }

  Future<String?> exportReflectionsToCsv(DatabaseService dbService) async {
    final data = await dbService.getTaskAndReflectionData();
    if (data.isEmpty) {
      return null;
    }

    final List<List<dynamic>> csvData = [
      [
        'task_name',
        'scheduled_date',
        'scheduled_time',
        'completion_time',
        'reflection',
      ],
      ...data.map((row) {
        final timeParts = row['scheduled_time'].split(':');
        final hour = timeParts[0].padLeft(2, '0');
        final minute = timeParts[1].padLeft(2, '0');
        final formattedTime = '$hour:$minute';
        return [
          row['task_name'],
          row['scheduled_date'],
          formattedTime,
          row['completion_time'],
          row['reflection_text'],
        ];
      }),
    ];

    final String csvString = const ListToCsvConverter().convert(csvData);
    final dir = await getApplicationDocumentsDirectory();
    final filePath = join(dir.path, 'reflections_export.csv');
    final file = File(filePath);
    await file.writeAsBytes(utf8.encode('\uFEFF$csvString'));
    return filePath;
  }

  Future<String?> exportMoodsToCsv(DatabaseService dbService) async {
    final data = await dbService.getAllMoodEntries();
    if (data.isEmpty) {
      return null;
    }

    final List<List<dynamic>> csvData = [
      ['moods', 'timestamp', 'text_entry'], // CSV header
      ...data.map(
        (entry) => [
          entry.moods,
          entry.timestamp.toIso8601String(),
          entry.textEntry ?? '', // Handle null textEntry
        ],
      ),
    ];

    final String csvString = const ListToCsvConverter().convert(csvData);
    final dir = await getApplicationDocumentsDirectory();
    final filePath = join(dir.path, 'mood_entries_export.csv');
    final file = File(filePath);
    await file.writeAsBytes(utf8.encode('\uFEFF$csvString'));
    return filePath;
  }
}
