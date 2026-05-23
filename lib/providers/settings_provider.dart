import 'package:flutter/material.dart';

class SettingsProvider extends ChangeNotifier {
  /// 🔔 Notifications
  bool remindersEnabled = false;
  TimeOfDay defaultReminderTime = const TimeOfDay(hour: 9, minute: 0);
  int snoozeMinutes = 10;

  /// 🎨 Priority Colors
  bool showPriorityColors = true;
  Color highPriorityColor = Colors.red;
  Color mediumPriorityColor = Colors.orange;
  Color lowPriorityColor = Colors.green;

  /// 🗂 Categories
  final Map<String, Color> categories = {
    'General': Colors.blueGrey,
    'Work': Colors.blue,
    'Personal': Colors.purple,
    'Shopping': Colors.green,
    'Health': Colors.red,
    'Study': Colors.orange,
  };

  /// 📋 Display Preferences
  String defaultSort = 'priority';
  bool showCompletedTasks = true;
  bool showArchivedTasks = false;

  /// 📦 Archiving
  bool archivingEnabled = true;
  int autoArchiveDays = 7;

  /// 🔤 Font size for task details
  double taskFontSize = 16.0; // default font size

  // ---------------- UPDATE METHODS ----------------

  void toggleReminders(bool value) {
    remindersEnabled = value;
    notifyListeners();
  }

  void updateReminderTime(TimeOfDay time) {
    defaultReminderTime = time;
    notifyListeners();
  }

  void updateSnooze(int minutes) {
    snoozeMinutes = minutes;
    notifyListeners();
  }

  void togglePriorityColors(bool value) {
    showPriorityColors = value;
    notifyListeners();
  }

  void updatePriorityColor(String level, Color color) {
    if (level == 'high') highPriorityColor = color;
    if (level == 'medium') mediumPriorityColor = color;
    if (level == 'low') lowPriorityColor = color;
    notifyListeners();
  }

  void addCategory(String name, Color color) {
    categories[name] = color;
    notifyListeners();
  }

  void deleteCategory(String name) {
    categories.remove(name);
    notifyListeners();
  }

  void updateSorting(String value) {
    defaultSort = value;
    notifyListeners();
  }

  void toggleCompletedVisibility(bool value) {
    showCompletedTasks = value;
    notifyListeners();
  }

  void toggleArchivedVisibility(bool value) {
    showArchivedTasks = value;
    notifyListeners();
  }

  void toggleArchiving(bool value) {
    archivingEnabled = value;
    notifyListeners();
  }

  void updateAutoArchiveDays(int days) {
    autoArchiveDays = days;
    notifyListeners();
  }

  /// ⚡ Update font size
  void updateTaskFontSize(double size) {
    taskFontSize = size;
    notifyListeners();
  }

  /// ⚠️ DATA RESET (safe placeholder)
  void resetAllSettings() {
    remindersEnabled = true;
    defaultReminderTime = const TimeOfDay(hour: 9, minute: 0);
    snoozeMinutes = 10;
    showPriorityColors = true;
    defaultSort = 'priority';
    showCompletedTasks = true;
    showArchivedTasks = false;
    archivingEnabled = true;
    autoArchiveDays = 7;
    taskFontSize = 16.0; // reset font size
    notifyListeners();
  }

  void updateCategoryColor(String category, Color selectedColor) {
    if (categories.containsKey(category)) {
      categories[category] = selectedColor;
      notifyListeners();
    }
  }
}
