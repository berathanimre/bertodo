import 'package:flutter/material.dart';
import 'package:bertodo/services/settings_service.dart';
import 'package:bertodo/services/database_service.dart';
import 'package:bertodo/services/notification_service.dart';

class SettingsProvider with ChangeNotifier {
  final SettingsService _settingsService = SettingsService();

  SettingsProvider({required String initialThemeMode})
    : _themeMode = initialThemeMode;
  final NotificationService _notificationService = NotificationService();
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  int _snoozeDuration = 10;
  String _themeMode; // Will be initialized in constructor
  String _backupFrequency = 'none';
  bool _cloudSyncEnabled = false;
  String _notificationSound = 'default';

  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;
  int get snoozeDuration => _snoozeDuration;
  String get themeMode => _themeMode;
  String get backupFrequency => _backupFrequency;
  bool get cloudSyncEnabled => _cloudSyncEnabled;
  String get notificationSound => _notificationSound;

  Future<void> loadSettings() async {
    _soundEnabled = await _settingsService.getNotificationSound();
    _vibrationEnabled = await _settingsService.getNotificationVibration();
    _snoozeDuration = await _settingsService.getSnoozeDuration();
    _themeMode = await _settingsService.getThemeMode();
    _backupFrequency = await _settingsService.getBackupFrequency();
    _cloudSyncEnabled = await _settingsService.getCloudSyncEnabled();
    _notificationSound = await _settingsService.getNotificationSoundName();
    notifyListeners();
  }

  Future<void> updateSetting(String key, dynamic value) async {
    await _settingsService.saveSetting(key, value);
    await loadSettings();
  }

  Future<void> exportData() async {
    await _settingsService.exportData(DatabaseService());
  }

  Future<void> importData() async {
    await _settingsService.importData(DatabaseService());
    notifyListeners();
  }

  Future<void> clearData() async {
    await _notificationService
        .cancelAllNotifications(); // Cancel all pending notifications
    await _settingsService.clearData(DatabaseService());
    notifyListeners();
  }

  Future<String?> exportReflectionsToCsv() async {
    return await _settingsService.exportReflectionsToCsv(DatabaseService());
  }

  Future<String?> exportMoodsToCsv() async {
    return await _settingsService.exportMoodsToCsv(DatabaseService());
  }
}
