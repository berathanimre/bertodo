# Project Overview (lib directory)

This document outlines the responsibilities of key files and directories within the `lib` folder of the Bertodo application.

## Directory Structure

- `lib/models`: Defines the data structures used throughout the application.
- `lib/providers`: Manages the state and provides data to different parts of the application.
- `lib/screens`: Contains the UI components and logic for different views/pages of the application.
- `lib/services`: Handles external interactions, data persistence, and background tasks.
- `lib/widgets`: Reusable UI components (no files found in this directory during analysis).

## File Responsibilities

### `lib/main.dart`
This is the entry point of the Flutter application. It initializes necessary services like `NotificationService`, reschedules notifications using `BootstrapService`, and sets up `MultiProvider` for state management (`TaskProvider`, `NotToDoProvider`, `SettingsProvider`). It defines the root `TodoApp` widget, which configures the application's theme based on `SettingsProvider` and sets `MainScreen` as the home screen.

### `lib/models/`
- `lib/models/milestone.dart`: Defines the `Milestone` data model, likely representing progress points or achievements related to "Not To Do" items. It includes fields for `notToDoId`, `milestoneDays`, and `achievedAt`.
- `lib/models/not_to_do.dart`: Defines the `NotToDo` data model, representing habits or actions the user wants to avoid. It includes fields like `name`, `goalDays`, `reminderTime`, `currentStreak`, and `lastCheckedDate`.
- `lib/models/recurring_task.dart`: Defines the `RecurringTask` data model, representing tasks that repeat on a schedule. It includes fields for `title`, `description`, `reminderTime`, `startDate`, `recurrenceType`, and `recurrenceValue`.
- `lib/models/reflection.dart`: Defines the `Reflection` data model, likely for storing user reflections or notes associated with a task. It includes `taskId` and `reflection` content.
- `lib/models/task.dart`: Defines the `Task` data model, representing a single, one-off task. It includes fields for `title`, `description`, `dueDate`, `reminderTime`, and `isCompleted`.
- `lib/models/task_completion.dart`: Defines the `TaskCompletion` data model, used to record the completion of a `RecurringTask`. It links to `recurringTaskId` and stores `completionDate` and an optional `reflection`.
- `lib/models/task_display_item.dart`: Defines `TaskDisplayItem`, a composite model used for displaying both one-off `Task` and `RecurringTask` objects uniformly in the UI. It includes common display properties and references to the original task objects.

### `lib/providers/`
- `lib/providers/not_to_do_provider.dart`: Manages the state and logic for "Not To Do" items. It interacts with `DatabaseService` to load, add, update, check, and delete `NotToDo` items, and with `NotificationService` to schedule and cancel notifications related to them. It also handles milestone tracking for "Not To Do" items.
- `lib/providers/settings_provider.dart`: Manages application settings. It uses `SettingsService` to load and save various settings like sound, vibration, snooze duration, theme mode, backup frequency, cloud sync, and notification sound. It also provides methods for exporting, importing, and clearing data.
- `lib/providers/task_provider.dart`: Manages the state and logic for both one-off and recurring tasks. It interacts with `DatabaseService` for CRUD operations on tasks and `NotificationService` for scheduling and canceling task notifications. It also includes logic for loading tasks based on a selected date, handling task completion, and bulk importing tasks.

### `lib/screens/`
- `lib/screens/main_screen.dart`: This is the main entry point for the UI, acting as a container for the primary navigation. It uses a `BottomNavigationBar` to switch between `HomeScreen` (To-Do), `NotToDoScreen` (Not to Do), and `SettingsScreen`.
- `lib/screens/not_to_do/add_not_to_do_screen.dart`: Provides the UI for adding new "Not To Do" items or editing existing ones. It includes input fields for the habit name, goal days, and reminder time, and interacts with `NotToDoProvider` to save changes.
- `lib/screens/not_to_do/not_to_do_screen.dart`: Displays a list of "Not To Do" items. It allows users to check off habits, view streaks, track progress towards goals, and provides options to edit or delete habits. It uses `NotToDoProvider` to manage the data and `ConfettiWidget` for visual feedback on success.
- `lib/screens/settings/active_alarms_screen.dart`: Displays a list of all currently scheduled local notifications (alarms) in the application, providing a debugging or informational view. It uses `NotificationService` to retrieve pending notification requests.
- `lib/screens/settings/bulk_import_dialog.dart`: A dialog for bulk importing tasks. Users can paste raw data (e.g., CSV-like format) and specify recurrence type, which is then processed by `TaskProvider`.
- `lib/screens/settings/settings_screen.dart`: Provides the UI for managing various application settings, including notification preferences (sound, vibration, snooze), theme mode, backup frequency, and data management (export, import, clear data). It interacts with `SettingsProvider` and `NotificationService`. It also includes debug options for testing notifications and viewing active alarms.
- `lib/screens/todo/add_task_screen.dart`: Provides the UI for adding new tasks (one-off or recurring) or editing existing ones. It includes input fields for title, description, due date, reminder time, and recurrence type, and interacts with `TaskProvider` to save changes.
- `lib/screens/todo/home_screen.dart`: Displays the main list of tasks for a selected date. It allows users to mark tasks as complete, view task details, and navigate to add new tasks or reflections. It uses `TaskProvider` to manage task data.
- `lib/screens/todo/reflection_screen.dart`: Provides a screen for users to add or edit reflections for completed tasks. It allows free-form text input and provides suggested tags. It interacts with `DatabaseService` to save reflections.

### `lib/services/`
- `lib/services/bootstrap_service.dart`: Contains static methods for application bootstrapping, specifically for re-scheduling notifications for incomplete tasks and "Not To Do" items when the application starts or after certain events.
- `lib/services/database_service.dart`: Manages all interactions with the SQLite database using `sqflite`. It handles database initialization, table creation, migrations, and provides CRUD (Create, Read, Update, Delete) operations for `Task`, `RecurringTask`, `TaskCompletion`, `Reflection`, `NotToDo`, and `Milestone` models. It also includes methods for exporting and importing all application data.
- `lib/services/notification_service.dart`: Handles local notifications using `flutter_local_notifications`. It initializes the notification plugin, requests permissions, and provides methods to schedule, cancel, and manage various types of notifications for tasks and "Not To Do" items.
- `lib/services/settings_service.dart`: Manages application settings persistence using `shared_preferences`. It provides methods to save and retrieve various user preferences like notification sound, vibration, snooze duration, theme mode, backup frequency, and cloud sync. It also orchestrates data export/import and clearing data by interacting with `DatabaseService`.

### `lib/widgets/`
(No files found in this directory during analysis.)
