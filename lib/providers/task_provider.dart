import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/db_helper.dart';
import '../services/notification_service.dart'; // ✅ Added for centralized scheduling

class TaskProvider with ChangeNotifier {
  List<Task> _tasks = [];
  List<Task> _trashedTasks = [];
  List<Task> _archivedTasks = [];

  TaskProvider();

  // ✅ Home tasks: Not archived, not deleted, sorted by Priority (High > Medium > Low)
  List<Task> get tasks {
    final homeTasks = _tasks.where((t) => !t.isArchived && !t.isDeleted).toList();
    
    // Priority Weight: High (3), Medium (2), Low (1), others (0)
    homeTasks.sort((a, b) {
      int weight(String p) {
        switch (p.toLowerCase()) {
          case 'high': return 3;
          case 'medium': return 2;
          case 'low': return 1;
          default: return 0;
        }
      }
      return weight(b.priority).compareTo(weight(a.priority));
    });
    
    return homeTasks;
  }

  // Favorite tasks
  List<Task> get favoriteTasks => _tasks.where((t) => t.isFavorite && !t.isDeleted).toList();

  // Trashed tasks
  List<Task> get trashedTasks => _trashedTasks;

  // Archived tasks
  List<Task> get archivedTasks => _archivedTasks;

  bool _isFirstLoad = true;
  bool _isRemindersEnabled = false; // ✅ Sync with SettingsProvider

  void setRemindersEnabled(bool value) {
    _isRemindersEnabled = value;
    notifyListeners();
  }

  Future<void> fetchTasks() async {
    _tasks = await DBHelper.instance.getTasks(isDeleted: false);
    _trashedTasks = await DBHelper.instance.getTasks(isDeleted: true);

    _archivedTasks = [];
    for (var task in _tasks) {
      if (task.isArchived) {
        _archivedTasks.add(task);
      }
    }

    if (_isFirstLoad) {
      _isFirstLoad = false;
    }

    notifyListeners();
  }

  /// Reschedule all active reminders (Safe for migration)
  Future<void> rescheduleAllAlarms({bool? enabled}) async {
    final bool isActuallyEnabled = enabled ?? _isRemindersEnabled;
    
    if (!isActuallyEnabled) {
      debugPrint("ℹ️ [TaskProvider] Reminders are disabled globally. Cancelling all instead.");
      await cancelAllAlarms();
      return;
    }
    
    debugPrint("🔄 [TaskProvider] Rescheduling all active alarms...");
    int count = 0;
    int skipped = 0;
    
    for (var task in _tasks) {
      if (task.reminderEnabled && !task.isCompleted && !task.isArchived && !task.isDeleted && task.dueDate != null) {
        // ✅ 5-second buffer to prevent immediate firing on launch
        if (task.dueDate!.isAfter(DateTime.now().add(const Duration(seconds: 5)))) {
          await NotificationService.scheduleNotification(
            id: task.id!,
            title: 'Task Reminder',
            body: task.title,
            scheduledDate: task.dueDate!,
          );
          count++;
        } else {
          skipped++;
        }
      }
    }
    debugPrint("✅ [TaskProvider] Rescheduling complete. $count alarms scheduled, $skipped skipped (past).");
  }

  /// ✅ New helper to properly clear all background alarms
  Future<void> cancelAllAlarms() async {
    debugPrint("🗑️ [TaskProvider] Cancelling ALL background alarms...");
    for (var task in _tasks) {
      if (task.id != null) {
        await NotificationService.cancelNotification(task.id!);
      }
    }
    await NotificationService.cancelAllNotifications();
    debugPrint("✅ [TaskProvider] All alarms cancelled.");
  }

  /// Add task
  Future<void> addTask(Task task) async {
    int id = await DBHelper.instance.insertTask(task);
    task.id = id;

    _tasks.add(task);

    // 2️⃣ Centralized Alarm Scheduling (Check Global + Local)
    if (_isRemindersEnabled && task.reminderEnabled && task.dueDate != null) {
      await NotificationService.scheduleNotification(
        id: task.id!,
        title: 'Task Reminder',
        body: task.title,
        scheduledDate: task.dueDate!,
      );
    }

    if (task.isArchived) {
      if (!_archivedTasks.any((t) => t.id == task.id)) {
        _archivedTasks.add(task);
      }
    }

    notifyListeners();
  }

  /// Update task
  Future<void> updateTask(Task task) async {
    await DBHelper.instance.updateTask(task);

    // 1️⃣ Update Local State
    int index = _tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _tasks[index] = task;
    } else {
      int trashIndex = _trashedTasks.indexWhere((t) => t.id == task.id);
      if (trashIndex != -1) {
        _trashedTasks[trashIndex] = task;
      }
    }

    // 2️⃣ Centralized Alarm Management
    await NotificationService.cancelNotification(task.id!);
    
    // Re-schedule if still enabled and not deleted/completed AND global is ON
    if (_isRemindersEnabled && task.reminderEnabled && !task.isCompleted && !task.isDeleted && !task.isArchived && task.dueDate != null) {
      await NotificationService.scheduleNotification(
        id: task.id!,
        title: 'Task Reminder',
        body: task.title,
        scheduledDate: task.dueDate!,
      );
    }

    if (task.isArchived && !task.isDeleted) {
      if (!_archivedTasks.any((t) => t.id == task.id)) {
        _archivedTasks.add(task);
      }
    } else {
      _archivedTasks.removeWhere((t) => t.id == task.id);
    }

    notifyListeners();
  }

  /// Move to trash
  Future<void> moveToTrash(Task task) async {
    task.isDeleted = true;
    
    // 1️⃣ Cancel alarm when moving to trash
    await NotificationService.cancelNotification(task.id!);
    
    await updateTask(task);

    _tasks.removeWhere((t) => t.id == task.id);
    _trashedTasks.add(task);
    _archivedTasks.removeWhere((t) => t.id == task.id);

    notifyListeners();
  }

  /// Restore from trash
  void restoreTask(Task task) async {
    task.isDeleted = false;
    task.isArchived = false; // ✅ Ensure it is no longer archived when restored
    await updateTask(task);

    _trashedTasks.removeWhere((t) => t.id == task.id);
    if (!_tasks.any((t) => t.id == task.id)) {
      _tasks.add(task);
    }

    notifyListeners();
  }

  /// Permanently delete trashed task
  void permanentlyDeleteTask(Task task) async {
    // 1️⃣ Ensure alarm is truly gone
    await NotificationService.cancelNotification(task.id!);
    
    await DBHelper.instance.deleteTask(task.id!);
    _trashedTasks.removeWhere((t) => t.id == task.id);
    _archivedTasks.removeWhere((t) => t.id == task.id);
    notifyListeners();
  }

  /// ✅ FIXED: Delete from Archive (Proper Unarchive)
  Future<void> deleteArchivedTask(Task task) async {
    // Instead of deleting from DB, we UNARCHIVE properly
    task.isArchived = false;
    await updateTask(task);
  }

  /// Toggle favorite
  void toggleFavorite(Task task) {
    task.isFavorite = !task.isFavorite;
    updateTask(task);
  }

  /// Remove from favorites
  void removeFromFavorites(Task task) {
    task.isFavorite = false;
    updateTask(task);
  }

  /// Toggle completed
  void toggleCompleted(Task task, bool value) {
    task.isCompleted = value;
    updateTask(task); // ✅ This now handles the alarm cancellation
  }

  /// Toggle archived
  void toggleArchived(Task task) {
    task.isArchived = !task.isArchived;
    updateTask(task); // ✅ This now handles alarm state
  }

  /// Clear all tasks
  Future<void> clearAllTasks() async {
    for (var task in List<Task>.from(_tasks)) {
      await DBHelper.instance.deleteTask(task.id!);
    }
    for (var task in List<Task>.from(_trashedTasks)) {
      await DBHelper.instance.deleteTask(task.id!);
    }

    _tasks.clear();
    _trashedTasks.clear();
    _archivedTasks.clear();

    notifyListeners();
  }

  /// Rename category
  void renameCategory(String oldName, String newName) {
    for (var task in _tasks) {
      if (task.category == oldName) {
        task.category = newName;
        updateTask(task);
      }
    }
  }

  /// Remove category
  void removeCategory(String category) {
    for (var task in _tasks) {
      if (task.category == category) {
        task.category = 'General';
        updateTask(task);
      }
    }
  }

  /// Delete task by ID (HomeScreen only)
  void deleteTask(int i) async {
    int index = _tasks.indexWhere((t) => t.id == i);
    if (index != -1) {
      await moveToTrash(_tasks[index]);
    }
  }
}

