import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import '../models/task.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._init();
  static Database? _database;

  DBHelper._init();

  /// Database getter
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tidy_notes.db');
    return _database!;
  }

  /// Initialize the DB
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4, // ✅ Bumped to v4 for ID renumbering
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  /// Create table
  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        priority TEXT,
        category TEXT,
        createdAt TEXT,
        dueDate TEXT,
        isCompleted INTEGER DEFAULT 0,
        isFavorite INTEGER DEFAULT 0,
        isDeleted INTEGER DEFAULT 0,
        isArchived INTEGER DEFAULT 0,
        reminderEnabled INTEGER DEFAULT 0,
        subtasks TEXT
      )
    ''');
  }

  /// Upgrade DB
  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE tasks ADD COLUMN isDeleted INTEGER DEFAULT 0');
      await db.execute(
          'ALTER TABLE tasks ADD COLUMN isArchived INTEGER DEFAULT 0');
      await db.execute(
          'ALTER TABLE tasks ADD COLUMN isFavorite INTEGER DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute(
          'ALTER TABLE tasks ADD COLUMN reminderEnabled INTEGER DEFAULT 0');
    }
    if (oldVersion < 4) {
      // 🚨 CRITICAL MIGRATION: Reset all IDs to small integers for Alarm Manager compatibility
      await db.transaction((txn) async {
        // 1. Fetch all existing tasks
        final List<Map<String, dynamic>> tasksData = await txn.query('tasks');
        
        // 2. Drop and recreate the table to reset autoincrement
        await txn.execute('DROP TABLE IF EXISTS tasks');
        await txn.execute('''
          CREATE TABLE tasks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            description TEXT,
            priority TEXT,
            category TEXT,
            createdAt TEXT,
            dueDate TEXT,
            isCompleted INTEGER DEFAULT 0,
            isFavorite INTEGER DEFAULT 0,
            isDeleted INTEGER DEFAULT 0,
            isArchived INTEGER DEFAULT 0,
            reminderEnabled INTEGER DEFAULT 0,
            subtasks TEXT
          )
        ''');

        // 3. Re-insert tasks without their old IDs to trigger new small IDs
        for (final taskMap in tasksData) {
          final map = Map<String, dynamic>.from(taskMap);
          map.remove('id'); // Remove the huge timestamp ID
          await txn.insert('tasks', map);
        }
      });
    }
  }

  /// Insert task
  Future<int> insertTask(Task task) async {
    final db = await instance.database;
    final taskMap = task.toMap();

    taskMap['subtasks'] = jsonEncode(task.subtasks);
    taskMap['isCompleted'] = task.isCompleted ? 1 : 0;
    taskMap['isFavorite'] = task.isFavorite ? 1 : 0;
    taskMap['isDeleted'] = task.isDeleted ? 1 : 0;
    taskMap['isArchived'] = task.isArchived ? 1 : 0;
    taskMap['reminderEnabled'] = task.reminderEnabled ? 1 : 0;

    return await db.insert('tasks', taskMap);
  }

  /// Fetch tasks (FIXED)
  Future<List<Task>> getTasks({required bool isDeleted}) async {
    final db = await instance.database;

    final maps = await db.query(
      'tasks',
      where: 'isDeleted = ?',
      whereArgs: [isDeleted ? 1 : 0],
      orderBy: 'createdAt DESC',
    );

    return maps.map((row) {
      final map = Map<String, dynamic>.from(row);
      if (map['subtasks'] != null && map['subtasks'].toString().isNotEmpty) {
        map['subtasks'] =
            List<String>.from(jsonDecode(map['subtasks'] as String));
      } else {
        map['subtasks'] = <String>[];
      }
      return Task.fromMap(map);
    }).toList();
  }

  /// Fetch single task by ID
  Future<Task?> getTaskById(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final map = Map<String, dynamic>.from(maps.first);
      if (map['subtasks'] != null && map['subtasks'].toString().isNotEmpty) {
        map['subtasks'] =
            List<String>.from(jsonDecode(map['subtasks'] as String));
      } else {
        map['subtasks'] = <String>[];
      }
      return Task.fromMap(map);
    }
    return null;
  }

  /// Update task
  Future<int> updateTask(Task task) async {
    final db = await instance.database;
    final taskMap = task.toMap();

    taskMap['subtasks'] = jsonEncode(task.subtasks);
    taskMap['isCompleted'] = task.isCompleted ? 1 : 0;
    taskMap['isFavorite'] = task.isFavorite ? 1 : 0;
    taskMap['isDeleted'] = task.isDeleted ? 1 : 0;
    taskMap['isArchived'] = task.isArchived ? 1 : 0;
    taskMap['reminderEnabled'] = task.reminderEnabled ? 1 : 0;

    return await db.update(
      'tasks',
      taskMap,
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  /// Soft delete (Trash)
  Future<int> softDeleteTask(int id) async {
    final db = await instance.database;
    return await db.update(
      'tasks',
      {'isDeleted': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Permanent delete
  Future<int> deleteTask(int id) async {
    final db = await instance.database;
    return await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Close DB
  Future close() async {
    final db = await instance.database;
    await db.close();
  }
}
