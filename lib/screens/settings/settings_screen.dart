import 'package:bertodo/providers/not_to_do_provider.dart';
import 'package:bertodo/providers/settings_provider.dart';
import 'package:bertodo/providers/task_provider.dart';
import 'package:bertodo/screens/settings/active_alarms_screen.dart';
import 'package:bertodo/screens/settings/bulk_import_dialog.dart';
import 'package:bertodo/screens/settings/manage_reflection_tags_screen.dart';
import 'package:bertodo/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsProvider = Provider.of<SettingsProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ??
            (Theme.of(context).brightness == Brightness.dark ? Colors.grey[900] : Colors.white),
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor ??
            (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.grey[800]),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notifications Section
            _buildSection(
              context,
              title: 'Notifications',
              icon: Icons.notifications_rounded,
              children: [
                _buildSwitchTile(
                  context,
                  title: 'Sound',
                  subtitle: 'Play notification sounds',
                  value: settingsProvider.soundEnabled,
                  onChanged: (value) => settingsProvider.updateSetting('notification_sound', value),
                ),
                _buildSwitchTile(
                  context,
                  title: 'Vibration',
                  subtitle: 'Vibrate on notifications',
                  value: settingsProvider.vibrationEnabled,
                  onChanged: (value) => settingsProvider.updateSetting('notification_vibration', value),
                ),
                _buildSelectTile(
                  context,
                  title: 'Sound Type',
                  subtitle: settingsProvider.notificationSound,
                  onTap: () async {
                    final sounds = ['default', 'sound1', 'sound2', 'sound3'];
                    final selected = await _showSelectionDialog(
                      context,
                      'Notification Sound',
                      sounds,
                    );
                    if (selected != null) {
                      settingsProvider.updateSetting('notification_sound_name', selected);
                    }
                  },
                ),
                _buildSelectTile(
                  context,
                  title: 'Snooze Duration',
                  subtitle: '${settingsProvider.snoozeDuration} minutes',
                  onTap: () async {
                    final durations = [5, 15, 30];
                    final selected = await _showSelectionDialog(
                      context,
                      'Snooze Duration',
                      durations.map((d) => '$d minutes').toList(),
                    );
                    if (selected != null) {
                      final duration = durations[durations.map((d) => '$d minutes').toList().indexOf(selected)];
                      settingsProvider.updateSetting('snooze_duration', duration.toString());
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Appearance Section
            _buildSection(
              context,
              title: 'Appearance',
              icon: Icons.palette_rounded,
              children: [
                _buildSwitchTile(
                  context,
                  title: 'Dark Mode',
                  subtitle: 'Use dark theme',
                  value: settingsProvider.themeMode == 'dark',
                  onChanged: (value) => settingsProvider.updateSetting('theme_mode', value ? 'dark' : 'light'),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Data Management Section
            _buildSection(
              context,
              title: 'Data Management',
              icon: Icons.storage_rounded,
              children: [
                _buildSelectTile(
                  context,
                  title: 'Backup Frequency',
                  subtitle: settingsProvider.backupFrequency,
                  onTap: () async {
                    final frequencies = ['none', 'daily', 'weekly'];
                    final selected = await _showSelectionDialog(
                      context,
                      'Backup Frequency',
                      frequencies,
                    );
                    if (selected != null) {
                      settingsProvider.updateSetting('backup_frequency', selected);
                    }
                  },
                ),
                _buildSwitchTile(
                  context,
                  title: 'Cloud Sync',
                  subtitle: 'Future feature',
                  value: settingsProvider.cloudSyncEnabled,
                  onChanged: (value) => settingsProvider.updateSetting('cloud_sync_enabled', value),
                ),
                _buildActionTile(
                  context,
                  title: 'Export Data',
                  subtitle: 'Save your data',
                  icon: Icons.download_rounded,
                  onTap: () async {
                    await settingsProvider.exportData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data exported')),
                      );
                    }
                  },
                ),
                _buildActionTile(
                  context,
                  title: 'Import Data',
                  subtitle: 'Restore your data',
                  icon: Icons.upload_rounded,
                  onTap: () async {
                    await settingsProvider.importData();
                    if (context.mounted) {
                      Provider.of<TaskProvider>(context, listen: false).loadTasks(DateTime.now());
                      Provider.of<NotToDoProvider>(context, listen: false).loadNotToDoItems();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data imported')),
                      );
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Tools Section
            _buildSection(
              context,
              title: 'Tools',
              icon: Icons.build_rounded,
              children: [
                _buildActionTile(
                  context,
                  title: 'Manage Reflection Tags',
                  subtitle: 'Edit mood tags',
                  icon: Icons.local_offer_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ManageReflectionTagsScreen()),
                    );
                  },
                ),
                _buildActionTile(
                  context,
                  title: 'Bulk Import Tasks',
                  subtitle: 'Import multiple tasks',
                  icon: Icons.playlist_add_rounded,
                  onTap: () async {
                    await showDialog(
                      context: context,
                      builder: (context) => const BulkImportDialog(),
                    );
                    if (context.mounted) {
                      Provider.of<TaskProvider>(context, listen: false).loadTasks(DateTime.now());
                    }
                  },
                ),
                _buildActionTile(
                  context,
                  title: 'Export Reflections',
                  subtitle: 'Save as CSV',
                  icon: Icons.table_chart_rounded,
                  onTap: () async {
                    final String? filePath = await settingsProvider.exportReflectionsToCsv();
                    if (context.mounted) {
                      if (filePath == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('No reflections to export.')),
                        );
                        return;
                      }
                      final box = context.findRenderObject() as RenderBox?;
                      await Share.shareXFiles(
                        [XFile(filePath)],
                        text: 'Bertodo Reflections Export',
                        sharePositionOrigin: box!.localToGlobal(Offset.zero) & box.size,
                      );
                    }
                  },
                ),
                _buildActionTile(
                  context,
                  title: 'Export Mood Data',
                  subtitle: 'Save as CSV',
                  icon: Icons.mood_rounded,
                  onTap: () async {
                    final String? filePath = await settingsProvider.exportMoodsToCsv();
                    if (context.mounted) {
                      if (filePath == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('No mood data to export.')),
                        );
                        return;
                      }
                      final box = context.findRenderObject() as RenderBox?;
                      await Share.shareXFiles(
                        [XFile(filePath)],
                        text: 'Bertodo Mood Data Export',
                        sharePositionOrigin: box!.localToGlobal(Offset.zero) & box.size,
                      );
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Danger Zone Section
            _buildSection(
              context,
              title: 'Danger Zone',
              icon: Icons.warning_rounded,
              color: Colors.red,
              children: [
                _buildActionTile(
                  context,
                  title: 'Clear All Data',
                  subtitle: 'Delete everything',
                  icon: Icons.delete_forever_rounded,
                  color: Colors.red,
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Clear All Data'),
                        content: const Text('Are you sure you want to delete all tasks and habits?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Clear', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await settingsProvider.clearData();
                      if (context.mounted) {
                        Provider.of<TaskProvider>(context, listen: false).loadTasks(DateTime.now());
                        Provider.of<NotToDoProvider>(context, listen: false).loadNotToDoItems();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Data cleared')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Debug Section
            _buildSection(
              context,
              title: 'Debug & Info',
              icon: Icons.bug_report_rounded,
              children: [
                _buildActionTile(
                  context,
                  title: 'Active Alarms',
                  subtitle: 'View scheduled notifications',
                  icon: Icons.alarm_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ActiveAlarmsScreen()),
                    );
                  },
                ),
                _buildActionTile(
                  context,
                  title: 'Test Immediate',
                  subtitle: 'Show notification now',
                  icon: Icons.notification_add_rounded,
                  onTap: () => NotificationService().showImmediateNotification(),
                ),
                _buildActionTile(
                  context,
                  title: 'Test 10 Sec Delay',
                  subtitle: 'Schedule test notification',
                  icon: Icons.timer_rounded,
                  onTap: () => NotificationService().showTestNotification(),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Privacy Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.blue[900]?.withOpacity(0.1)
                    : Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.blue[700]!.withOpacity(0.3)
                      : Colors.blue[200]!,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.privacy_tip_rounded,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.blue[300]
                        : Colors.blue[600],
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All data is stored locally on this device. No data is sent to external servers.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.blue[200]
                            : Colors.blue[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
      BuildContext context, {
        required String title,
        required IconData icon,
        required List<Widget> children,
        Color? color,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: color ?? (Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[400]
                    : Colors.grey[600]),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color ?? (Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[300]
                      : Colors.grey[700]),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.black.withOpacity(0.2)
                    : Colors.black.withOpacity(0.03),
                spreadRadius: 0,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children.map((child) {
              final index = children.indexOf(child);
              return Column(
                children: [
                  child,
                  if (index < children.length - 1)
                    Divider(
                      height: 1,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[800]
                          : Colors.grey[200],
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchTile(
      BuildContext context, {
        required String title,
        required String subtitle,
        required bool value,
        required ValueChanged<bool> onChanged,
      }) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildSelectTile(
      BuildContext context, {
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildActionTile(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required VoidCallback onTap,
        Color? color,
      }) {
    return ListTile(
      leading: Icon(
        icon,
        size: 20,
        color: color ?? (Theme.of(context).brightness == Brightness.dark
            ? Colors.grey[400]
            : Colors.grey[600]),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      visualDensity: VisualDensity.compact,
    );
  }

  Future<String?> _showSelectionDialog(
      BuildContext context,
      String title,
      List<String> options,
      ) async {
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: options.map((option) => SimpleDialogOption(
          child: Text(option),
          onPressed: () => Navigator.pop(context, option),
        )).toList(),
      ),
    );
  }
}