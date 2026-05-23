// ignore_for_file: unintended_html_in_doc_comment

import 'package:flutter/material.dart';

class Task {
  int? id;

  String title;
  String description;
  String category;
  String priority;

  DateTime createdAt;
  DateTime? dueDate;

  bool isCompleted;
  bool isFavorite;
  bool isDeleted;
  bool isArchived;
  bool reminderEnabled;

  List<String> subtasks;

  Task({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.createdAt,
    this.dueDate,
    this.isCompleted = false,
    this.isFavorite = false,
    this.isDeleted = false,
    this.isArchived = false,
    this.reminderEnabled = false,
    List<String>? subtasks,
  }) : subtasks = subtasks ?? [];

  /// ✅ FIXED: no JSON here
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'priority': priority,
      'createdAt': createdAt.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'isCompleted': isCompleted ? 1 : 0,
      'isFavorite': isFavorite ? 1 : 0,
      'isDeleted': isDeleted ? 1 : 0,
      'isArchived': isArchived ? 1 : 0,
      'reminderEnabled': reminderEnabled ? 1 : 0,
      'subtasks': subtasks, // DBHelper handles JSON
    };
  }

  /// ✅ FIXED: accept List<String> directly
  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      category: map['category'] ?? 'General',
      priority: map['priority'],
      createdAt: DateTime.parse(map['createdAt']),
      dueDate:
          map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      isCompleted: map['isCompleted'] == 1,
      isFavorite: map['isFavorite'] == 1,
      isDeleted: map['isDeleted'] == 1,
      isArchived: map['isArchived'] == 1,
      reminderEnabled: map['reminderEnabled'] == 1,
      subtasks: map['subtasks'] != null
          ? List<String>.from(map['subtasks'])
          : <String>[],
    );
  }

  // Calendar support
  DateTime get date => dueDate ?? createdAt;

  // Home screen safety
  DateTime get createdDate => createdAt;

  Color get priorityColor {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  /// ✅ Added: isOverdue getter for Calendar warning icon
  bool get isOverdue {
    if (dueDate == null) return false;
    if (isCompleted) return false;
    return dueDate!.isBefore(DateTime.now());
  }
}
