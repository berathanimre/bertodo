import 'package:bertodo/models/milestone.dart';
import 'package:bertodo/models/not_to_do.dart';
import 'package:bertodo/models/reflection.dart';
import 'package:bertodo/models/task.dart';
import 'package:bertodo/models/recurring_task.dart';
import 'package:bertodo/models/task_completion.dart';
import 'package:bertodo/models/mood_entry.dart'; // Import MoodEntry
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'todo_app.db');
    return openDatabase(
      path,
      version: 7,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE not_to_do ADD COLUMN reminder_time TEXT NOT NULL DEFAULT "09:00"',
          );
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE tasks RENAME TO one_off_tasks');
          await db.execute('''
            CREATE TABLE recurring_tasks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              description TEXT,
              reminder_time TEXT NOT NULL,
              start_date TEXT NOT NULL,
              recurrence_type TEXT NOT NULL,
              recurrence_value INTEGER
            )
          ''');
          await db.execute('''
            CREATE TABLE task_completions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              recurring_task_id INTEGER NOT NULL,
              completion_date TEXT NOT NULL,
              reflection TEXT,
              FOREIGN KEY (recurring_task_id) REFERENCES recurring_tasks (id)
            )
          ''');
          // This is a simple migration. A more complex one would involve moving data.
          // For now, we assume reflections for old tasks might be orphaned or need manual migration.
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE recurring_tasks ADD COLUMN notification_id INTEGER',
          );
        }
        if (oldVersion < 5) {
          // Change recurrence_value from INTEGER to TEXT
          // SQLite doesn't support direct ALTER COLUMN TYPE, so we need to recreate the table.
          await db.execute(
            'CREATE TEMPORARY TABLE recurring_tasks_backup(id, title, description, reminder_time, start_date, recurrence_type, recurrence_value, notification_id)',
          );
          await db.execute(
            'INSERT INTO recurring_tasks_backup SELECT id, title, description, reminder_time, start_date, recurrence_type, recurrence_value, notification_id FROM recurring_tasks',
          );
          await db.execute('DROP TABLE recurring_tasks');
          await db.execute('''
            CREATE TABLE recurring_tasks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              description TEXT,
              reminder_time TEXT NOT NULL,
              start_date TEXT NOT NULL,
              recurrence_type TEXT NOT NULL,
              recurrence_value TEXT, -- Changed to TEXT
              notification_id INTEGER
            )
          ''');
          await db.execute(
            'INSERT INTO recurring_tasks SELECT id, title, description, reminder_time, start_date, recurrence_type, recurrence_value, notification_id FROM recurring_tasks_backup',
          );
          await db.execute('DROP TABLE recurring_tasks_backup');
        }
        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE mood_entries (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              moods TEXT NOT NULL,
              timestamp TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 7) {
          await db.execute(
            'ALTER TABLE mood_entries ADD COLUMN textEntry TEXT',
          );
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    // Tables from original app
    await db.execute('''
      CREATE TABLE one_off_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        due_date TEXT NOT NULL,
        reminder_time TEXT NOT NULL,
        is_completed INTEGER NOT NULL,
        notification_id INTEGER,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE reflections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER NOT NULL,
        reflection TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (task_id) REFERENCES one_off_tasks (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE not_to_do (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        goal_days INTEGER,
        reminder_time TEXT NOT NULL,
        current_streak INTEGER NOT NULL,
        last_checked_date TEXT,
        notification_id INTEGER,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE milestones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        not_to_do_id INTEGER NOT NULL,
        milestone_days INTEGER NOT NULL,
        achieved_at TEXT,
        FOREIGN KEY (not_to_do_id) REFERENCES not_to_do (id) ON DELETE CASCADE
      )
    ''');
    // New tables for recurring tasks
    await db.execute('''
      CREATE TABLE recurring_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        reminder_time TEXT NOT NULL,
        start_date TEXT NOT NULL,
        recurrence_type TEXT NOT NULL,
        recurrence_value TEXT, -- Changed to TEXT
        notification_id INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE task_completions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recurring_task_id INTEGER NOT NULL,
        completion_date TEXT NOT NULL,
        reflection TEXT,
        FOREIGN KEY (recurring_task_id) REFERENCES recurring_tasks (id) ON DELETE CASCADE
      )
    ''');
    // New table for mood entries
    await db.execute('''
      CREATE TABLE mood_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        moods TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        textEntry TEXT
      )
    ''');
  }

  // --- One-Off Task Methods ---
  Future<int> insertOneOffTask(Task task) async {
    final db = await database;
    return await db.insert('one_off_tasks', task.toMap());
  }

  Future<List<Task>> getOneOffTasksByDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final maps = await db.query(
      'one_off_tasks',
      where: 'due_date >= ? AND due_date < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
    );
    return maps.map((map) => Task.fromMap(map)).toList();
  }

  Future<void> updateOneOffTask(Task task) async {
    final db = await database;
    await db.update(
      'one_off_tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> deleteOneOffTask(int id) async {
    final db = await database;
    await db.delete('one_off_tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteRecurringTaskSeries(int recurringTaskId) async {
    final db = await database;
    await db.delete(
      'recurring_tasks',
      where: 'id = ?',
      whereArgs: [recurringTaskId],
    );
    await db.delete(
      'task_completions',
      where: 'recurring_task_id = ?',
      whereArgs: [recurringTaskId],
    );
  }

  // --- Recurring Task Methods ---
  Future<int> insertRecurringTask(RecurringTask task) async {
    final db = await database;
    return await db.insert('recurring_tasks', task.toMap());
  }

  Future<void> updateRecurringTask(RecurringTask task) async {
    final db = await database;
    await db.update(
      'recurring_tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<List<RecurringTask>> getActiveRecurringTasks(DateTime date) async {
    final db = await database;
    final maps = await db.query(
      'recurring_tasks',
      where: 'start_date <= ?',
      whereArgs: [date.toIso8601String()],
    );
    return maps.map((map) => RecurringTask.fromMap(map)).toList();
  }

  // --- Task Completion Methods ---
  Future<int> insertTaskCompletion(TaskCompletion completion) async {
    final db = await database;
    return await db.insert('task_completions', completion.toMap());
  }

  Future<void> updateTaskCompletion(TaskCompletion completion) async {
    final db = await database;
    await db.update(
      'task_completions',
      completion.toMap(),
      where: 'id = ?',
      whereArgs: [completion.id],
    );
  }

  Future<List<TaskCompletion>> getTaskCompletionsForDate(
    int recurringTaskId,
    DateTime date,
  ) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final maps = await db.query(
      'task_completions',
      where:
          'recurring_task_id = ? AND completion_date >= ? AND completion_date < ?',
      whereArgs: [
        recurringTaskId,
        start.toIso8601String(),
        end.toIso8601String(),
      ],
    );
    return maps.map((map) => TaskCompletion.fromMap(map)).toList();
  }

  // --- Reflection Methods (for one-off tasks) ---
  Future<void> insertReflection(Reflection reflection) async {
    final db = await database;
    await db.insert('reflections', reflection.toMap());
  }

  Future<Reflection?> getReflectionByTaskId(int taskId) async {
    final db = await database;
    final maps = await db.query(
      'reflections',
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
    return maps.isNotEmpty ? Reflection.fromMap(maps.first) : null;
  }

  Future<void> updateReflection(Reflection reflection) async {
    final db = await database;
    await db.update(
      'reflections',
      reflection.toMap(),
      where: 'id = ?',
      whereArgs: [reflection.id],
    );
  }

  // --- Not-To-Do Methods (unchanged) ---
  Future<int> insertNotToDo(NotToDo notToDo) async {
    final db = await database;
    return await db.insert('not_to_do', notToDo.toMap());
  }

  Future<List<NotToDo>> getNotToDoItems() async {
    final db = await database;
    final maps = await db.query('not_to_do');
    return maps.map((map) => NotToDo.fromMap(map)).toList();
  }

  Future<void> updateNotToDo(NotToDo notToDo) async {
    final db = await database;
    await db.update(
      'not_to_do',
      notToDo.toMap(),
      where: 'id = ?',
      whereArgs: [notToDo.id],
    );
  }

  Future<void> deleteNotToDo(int id) async {
    final db = await database;
    await db.delete('not_to_do', where: 'id = ?', whereArgs: [id]);
    await db.delete('milestones', where: 'not_to_do_id = ?', whereArgs: [id]);
  }

  // --- Milestone Methods (unchanged) ---
  Future<void> insertMilestone(Milestone milestone) async {
    final db = await database;
    await db.insert('milestones', milestone.toMap());
  }

  Future<void> updateMilestone(Milestone milestone) async {
    final db = await database;
    await db.update(
      'milestones',
      milestone.toMap(),
      where: 'id = ?',
      whereArgs: [milestone.id],
    );
  }

  Future<List<Milestone>> getMilestonesByNotToDoId(int notToDoId) async {
    final db = await database;
    final maps = await db.query(
      'milestones',
      where: 'not_to_do_id = ?',
      whereArgs: [notToDoId],
    );
    return maps.map((map) => Milestone.fromMap(map)).toList();
  }

  // --- Mood Entry Methods ---
  Future<int> insertMoodEntry(MoodEntry entry) async {
    final db = await database;
    return await db.insert('mood_entries', entry.toMap());
  }

  Future<MoodEntry?> getLatestMoodEntry() async {
    final db = await database;
    final maps = await db.query(
      'mood_entries',
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    return maps.isNotEmpty ? MoodEntry.fromMap(maps.first) : null;
  }

  Future<List<MoodEntry>> getAllMoodEntries() async {
    // New method
    final db = await database;
    final maps = await db.query(
      'mood_entries',
      orderBy: 'timestamp ASC', // Order by timestamp for CSV export
    );
    return maps.map((map) => MoodEntry.fromMap(map)).toList();
  }

  Future<void> deleteLatestMoodEntry() async {
    final db = await database;
    await db.delete(
      'mood_entries',
      where: 'id = (SELECT MAX(id) FROM mood_entries)',
    );
  }

  // --- Export/Import/Clear Methods (need updates) ---
  Future<Map<String, List>> exportData() async {
    final db = await database;
    return {
      'one_off_tasks': await db.query('one_off_tasks'),
      'reflections': await db.query('reflections'),
      'recurring_tasks': await db.query('recurring_tasks'),
      'task_completions': await db.query('task_completions'),
      'not_to_do': await db.query('not_to_do'),
      'milestones': await db.query('milestones'),
      'mood_entries': await db.query('mood_entries'),
    };
  }

  Future<void> importData(Map<String, List> data) async {
    final db = await database;
    final batch = db.batch();
    final tables = [
      'one_off_tasks',
      'reflections',
      'recurring_tasks',
      'task_completions',
      'not_to_do',
      'milestones',
      'mood_entries',
    ];
    for (var table in tables) {
      batch.delete(table);
      if (data.containsKey(table)) {
        for (var item in data[table]!) {
          batch.insert(table, item);
        }
      }
    }
    await batch.commit();
  }

  Future<void> clearData() async {
    final db = await database;
    final tables = [
      'one_off_tasks',
      'reflections',
      'recurring_tasks',
      'task_completions',
      'not_to_do',
      'milestones',
      'mood_entries',
    ];
    for (var table in tables) {
      await db.delete(table);
    }
  }

  Future<List<Map<String, dynamic>>> getTaskAndReflectionData() async {
    final db = await database;
    // Query for one-off tasks with reflections
    final List<Map<String, dynamic>> oneOffReflections = await db.rawQuery('''
      SELECT
        T.title AS task_name,
        T.due_date AS scheduled_date,
        T.reminder_time AS scheduled_time,
        R.created_at AS completion_time,
        R.reflection AS reflection_text
      FROM one_off_tasks T
      JOIN reflections R ON T.id = R.task_id
      WHERE T.is_completed = 1
    ''');

    // Query for recurring tasks with completions and reflections
    final List<Map<String, dynamic>> recurringReflections = await db.rawQuery(
      '''
      SELECT
        RT.title AS task_name,
        RT.start_date AS scheduled_date,
        RT.reminder_time AS scheduled_time,
        TC.completion_date AS completion_time,
        TC.reflection AS reflection_text
      FROM recurring_tasks RT
      JOIN task_completions TC ON RT.id = TC.recurring_task_id
      WHERE TC.reflection IS NOT NULL AND TC.reflection != ''
    ''',
    );

    // Combine results
    final List<Map<String, dynamic>> combinedResults = [];
    combinedResults.addAll(oneOffReflections);
    combinedResults.addAll(recurringReflections);

    return combinedResults;
  }

  Future<List<Task>> getIncompleteOneOffTasks() async {
    final db = await database;
    final maps = await db.query(
      'one_off_tasks',
      where: 'is_completed = 0 AND due_date >= ?',
      whereArgs: [DateTime.now().toIso8601String()],
    );
    return maps.map((map) => Task.fromMap(map)).toList();
  }
}
