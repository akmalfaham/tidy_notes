// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import 'add_edit_task_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final Task task;
  const TaskDetailScreen({super.key, required this.task, required int taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _isDeleting = false;

  // 🎨 Color state
  Color _backgroundColor = Colors.white;
  Color _textColor = Colors.black;

  void _changeColor(Color color) {
    setState(() {
      _backgroundColor = color;
      _textColor = Colors.white;
    });
  }

  void _resetToDefault() {
    setState(() {
      _backgroundColor = Colors.white;
      _textColor = Colors.black;
    });
  }

  void _showColorPicker() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select a color',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              Wrap(
                spacing: 12,
                children: [
                  _colorCircle(Colors.blue),
                  _colorCircle(Colors.green),
                  _colorCircle(Colors.red),
                  _colorCircle(Colors.purple),
                  _colorCircle(Colors.orange),
                  _colorCircle(Colors.teal),
                ],
              ),

              const SizedBox(height: 20),

              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Change to default'),
                onTap: () {
                  _resetToDefault();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _colorCircle(Color color) {
    return GestureDetector(
      onTap: () {
        _changeColor(color);
        Navigator.pop(context);
      },
      child: CircleAvatar(
        backgroundColor: color,
        radius: 22,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context);

    Future<void> deleteTask() async {
      setState(() {
        _isDeleting = true;
      });

      final navigator = Navigator.of(context);
      taskProvider.deleteTask(widget.task.id!);
      if (!mounted) return;
      navigator.pop();
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: _textColor,
        elevation: 0,
        title: const Text('Task Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.color_lens),
            onPressed: _showColorPicker,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditTaskScreen(task: widget.task),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _isDeleting ? null : deleteTask,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Title: ${widget.task.title}',
              style: TextStyle(
                fontSize: settings.taskFontSize + 4,
                fontWeight: FontWeight.bold,
                color: _textColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Description: ${widget.task.description}',
              style: TextStyle(
                fontSize: settings.taskFontSize,
                color: _textColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Priority: ${widget.task.priority}',
              style: TextStyle(
                fontSize: settings.taskFontSize,
                color: _textColor,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Created at: ${widget.task.createdAt.toLocal()}'.split('.')[0],
              style: TextStyle(
                fontSize: settings.taskFontSize - 2,
                color: _textColor.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Completed: ${widget.task.isCompleted ? "Yes" : "No"}',
              style: TextStyle(
                fontSize: settings.taskFontSize,
                color: _textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
