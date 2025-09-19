import 'package:bertodo/services/database_service.dart';
import 'package:bertodo/services/notification_service.dart';

class BootstrapService {
  static Future<void> rescheduleNotifications() async {
    final dbService = DatabaseService();
    final notificationService = NotificationService();

    // Re-schedule tasks
    final incompleteTasks = await dbService.getIncompleteOneOffTasks();
    for (final task in incompleteTasks) {
      if (task.notificationId != null) {
        await notificationService.scheduleTaskNotification(
          task,
          task.notificationId!,
        );
      }
    }

    // Re-schedule not-to-do items
    final notToDoItems = await dbService.getNotToDoItems();
    for (final notToDo in notToDoItems) {
      if (notToDo.notificationId != null) {
        await notificationService.scheduleNotToDoNotification(
          notToDo,
          notToDo.notificationId!,
        );
      }
    }
  }
}
