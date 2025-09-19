import 'package:bertodo/models/recurring_task.dart';
import 'package:bertodo/models/not_to_do.dart';
import 'package:bertodo/models/task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _notificationService =
      NotificationService._internal();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // Handle notification tapped logic here
      },
    );

    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  Future<void> scheduleNotification(
    int id,
    String title,
    String body,
    tz.TZDateTime scheduledDateTime, {
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'scheduled_channel',
          'Scheduled Notifications',
          channelDescription: 'Channel for scheduled notifications',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          enableVibration: true,
          playSound: true,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDateTime,
      platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  }

  Future<void> scheduleTaskNotification(Task task, int notificationId) async {
    try {
      final timeParts = task.reminderTime.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      // Create a local DateTime first
      final localScheduledDate = DateTime(
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
        hour,
        minute,
      );

      // Then convert it to a TZDateTime
      final scheduledDateTime = tz.TZDateTime.from(
        localScheduledDate,
        tz.local,
      );

      if (scheduledDateTime.isBefore(tz.TZDateTime.now(tz.local))) {
        // This path should ideally not be taken with correct UI, but is a safeguard.
        await showImmediateNotification(
          title: 'Failed to Schedule Notification',
          body: 'The time you selected is in the past.',
        );
        return;
      }

      await scheduleNotification(
        notificationId,
        task.title,
        task.description ?? '',
        scheduledDateTime,
      );
    } catch (e) {
      await showImmediateNotification(
        title: 'Error Scheduling Notification',
        body: e.toString(),
      );
    }
  }

  Future<void> scheduleNotToDoNotification(
    NotToDo notToDo,
    int notificationId,
  ) async {
    final timeParts = notToDo.reminderTime.split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);

    // Schedule for the next occurrence of the specified time
    final now = DateTime.now();
    var localScheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (localScheduledDate.isBefore(now)) {
      localScheduledDate = localScheduledDate.add(const Duration(days: 1));
    }

    final scheduledDateTime = tz.TZDateTime.from(localScheduledDate, tz.local);

    await scheduleNotification(
      notificationId,
      'Reminder: ${notToDo.name}',
      'Don\'t forget to keep up your streak!',
      scheduledDateTime,
      matchDateTimeComponents:
          DateTimeComponents.time, // Repeat daily at the same time
    );
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }

  // Test Methods
  Future<void> showImmediateNotification({String? title, String? body}) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'immediate_channel',
          'Immediate Notifications',
          channelDescription: 'Channel for immediate notifications',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.show(
      888,
      title ?? 'Immediate Test Notification',
      body ?? 'This is an immediate notification!',
      platformChannelSpecifics,
    );
  }

  Future<void> showTestNotification() async {
    final scheduledDateTime = tz.TZDateTime.now(
      tz.local,
    ).add(const Duration(seconds: 10));
    await scheduleNotification(
      999,
      '10-Second Test Notification',
      'This notification was scheduled 10 seconds ago!',
      scheduledDateTime,
    );
  }

  Future<List<PendingNotificationRequest>>
  getPendingNotificationRequests() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  Future<void> scheduleRecurringTaskNotification(
    RecurringTask task,
    int notificationId, {
    DateTime? fromDate,
  }) async {
    try {
      // Cancel any previously scheduled notifications for this task
      await flutterLocalNotificationsPlugin.cancel(notificationId);

      final timeParts = task.reminderTime.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final now = tz.TZDateTime.now(tz.local);
      DateTime startSchedulingDate = now; // Always start from today

      // Schedule for the next 30 days
      for (int i = 0; i < 30; i++) {
        DateTime candidateDate = startSchedulingDate.add(Duration(days: i));

        // Skip if candidateDate is before the task's start date
        if (candidateDate.isBefore(task.startDate)) {
          continue;
        }

        bool shouldSchedule = false;

        switch (task.recurrenceType) {
          case 'daily':
            shouldSchedule = true;
            break;
          case 'weekly':
            if (task.recurrenceValue != null) {
              final weekdays =
                  task.recurrenceValue!.split(',').map(int.parse).toList();
              shouldSchedule = weekdays.contains(candidateDate.weekday);
            }
            break;
          case 'monthly':
            if (task.recurrenceValue != null) {
              final dayOfMonth = int.tryParse(task.recurrenceValue!);
              shouldSchedule =
                  (dayOfMonth != null && candidateDate.day == dayOfMonth);
            }
            break;
          case 'yearly':
            if (task.recurrenceValue != null) {
              final parts = task.recurrenceValue!.split('-');
              if (parts.length == 2) {
                final month = int.tryParse(parts[0]);
                final day = int.tryParse(parts[1]);
                shouldSchedule =
                    (month != null &&
                        day != null &&
                        candidateDate.month == month &&
                        candidateDate.day == day);
              }
            }
            break;
        }

        if (shouldSchedule) {
          final scheduledDateTime = tz.TZDateTime(
            tz.local,
            candidateDate.year,
            candidateDate.month,
            candidateDate.day,
            hour,
            minute,
          );

          // Only schedule if the time is in the future
          if (scheduledDateTime.isAfter(now)) {
            // Use a unique ID for each scheduled notification within the series
            // Combine base notificationId with a hash of the scheduled date/time
            final uniqueNotificationId =
                notificationId +
                scheduledDateTime.millisecondsSinceEpoch %
                    100000; // Simple unique ID
            await scheduleNotification(
              uniqueNotificationId,
              task.title,
              task.description ?? '',
              scheduledDateTime,
              matchDateTimeComponents: null, // No indefinite recurrence
            );
          }
        }
      }
    } catch (e) {
      await showImmediateNotification(
        title: 'Error Scheduling Recurring Notification',
        body: e.toString(),
      );
    }
  }
}
