// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart'; // ✅ Added for premium fonts
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';

class AddEditTaskScreen extends StatefulWidget {
  final Task? task;
  final DateTime? selectedDate;
  const AddEditTaskScreen({super.key, this.task, this.selectedDate});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _title;
  late String _description;
  String _priority = 'Low';
  String _category = 'General';
  late DateTime _dueDate;
  TimeOfDay _dueTime = const TimeOfDay(hour: 9, minute: 0);
  final List<String> _subtasks = [];
  bool _reminderEnabled = false;

  @override
  void initState() {
    super.initState();

    _dueDate = widget.task?.dueDate ?? widget.selectedDate ?? DateTime.now();

    if (widget.task != null) {
      _title = widget.task!.title;
      _description = widget.task!.description;
      _priority = widget.task!.priority;
      _category = widget.task!.category;
      _subtasks.addAll(widget.task!.subtasks);

      if (widget.task!.dueDate != null) {
        _dueTime = TimeOfDay(
          hour: widget.task!.dueDate!.hour,
          minute: widget.task!.dueDate!.minute,
        );
      }

      _reminderEnabled = widget.task!.reminderEnabled;
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime,
    );
    if (picked != null && mounted) {
      setState(() => _dueTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.grey[100], // ✅ Professional light gray background
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(230, 48, 46, 46), // ✅ Match logo/drawer
        elevation: 0,
        title: Text(
          widget.task == null ? 'Add Task' : 'Edit Task',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  initialValue: widget.task?.title ?? '',
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (val) =>
                      val == null || val.isEmpty ? 'Enter title' : null,
                  onSaved: (val) => _title = val!,
                ),
                TextFormField(
                  initialValue: widget.task?.description ?? '',
                  decoration: const InputDecoration(labelText: 'Description'),
                  onSaved: (val) => _description = val ?? '',
                ),
                DropdownButtonFormField<String>(
                  value: _priority,
                  items: const ['High', 'Medium', 'Low']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _priority = val);
                  },
                  decoration: const InputDecoration(labelText: 'Priority'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    'General',
                    'Work',
                    'Personal',
                    'Study',
                    'Shopping',
                    'Health'
                  ]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text('Due Date: ${_dueDate.toLocal()}'.split(' ')[0]),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      setState(() => _dueDate = picked);
                    }
                  },
                ),
                ListTile(
                  title: Text('Due Time: ${_dueTime.format(context)}'),
                  trailing: const Icon(Icons.access_time),
                  onTap: _pickTime,
                ),
                SwitchListTile(
                  title: const Text('Enable Reminder'),
                  value: _reminderEnabled,
                  onChanged: (val) async {
                    setState(() => _reminderEnabled = val);
                    if (val) {
                      final settings = Provider.of<SettingsProvider>(context, listen: false);
                      final tp = Provider.of<TaskProvider>(context, listen: false);
                      if (!settings.remindersEnabled) {
                        settings.toggleReminders(true);
                        tp.setRemindersEnabled(true);
                        await NotificationService.requestPermissions();
                      }
                    }
                  },
                ),
                const SizedBox(height: 32),
                Center(
                  child: SizedBox(
                    width: 200, // ✅ Medium fixed width
                    height: 48,  // ✅ Medium height
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black, // ✅ Professional black button
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        _formKey.currentState!.save();

                        final dueDateTime = DateTime(
                          _dueDate.year,
                          _dueDate.month,
                          _dueDate.day,
                          _dueTime.hour,
                          _dueTime.minute,
                        );

                        final taskId = widget.task?.id;

                        final task = Task(
                          id: taskId,
                          title: _title,
                          description: _description,
                          priority: _priority,
                          category: _category,
                          createdAt:
                              widget.task?.createdAt ?? DateTime.now(),
                          dueDate: dueDateTime,
                          isCompleted: widget.task?.isCompleted ?? false,
                          subtasks: _subtasks,
                          reminderEnabled: _reminderEnabled,
                        );

                        if (widget.task == null) {
                          await taskProvider.addTask(task);
                        } else {
                          await taskProvider.updateTask(task);
                        }

                        if (!mounted) return;
                        Navigator.pop(context, true);
                      },
                      child: Text(
                        widget.task == null ? 'Save task' : 'Update task', // ✅ DYNAMIC LABEL
                        style: GoogleFonts.lexend(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}