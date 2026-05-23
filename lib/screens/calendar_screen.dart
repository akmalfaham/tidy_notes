// ignore_for_file: unused_local_variable, no_leading_underscores_for_local_identifiers

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // ✅ Added for premium fonts
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart'; // ✅ Added for font size settings
import 'home_screen.dart';
import 'task_details_screen.dart';
import 'add_edit_task_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _filterCategory;
  String? _filterPriority;

  List<Task> _getTasksForDay(DateTime day, Map<DateTime, List<Task>> tasksByDate) {
    final tasks = tasksByDate[DateTime(day.year, day.month, day.day)] ?? [];
    return tasks.where((task) {
      if (_filterCategory != null && task.category != _filterCategory) return false;
      if (_filterPriority != null && task.priority != _filterPriority) return false;
      return true;
    }).toList();
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    
    return Consumer<TaskProvider>(
      builder: (context, taskProvider, _) {
        // Build tasksByDate dynamically from provider
        final Map<DateTime, List<Task>> _tasksByDate = {};
        for (var task in taskProvider.tasks) {
          if (task.dueDate == null) continue;
          final date = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
          _tasksByDate.putIfAbsent(date, () => []).add(task);
        }

        final tasksForSelectedDay = _selectedDay != null
            ? _getTasksForDay(_selectedDay!, _tasksByDate)
            : [];

        return Scaffold(
          backgroundColor: Colors.grey[100], // ✅ Professional light gray background
          appBar: AppBar(
            title: Text(
              'Calendar',
              style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.white), // ✅ Lexend font
            ),
            centerTitle: true,
            backgroundColor: const Color.fromARGB(230, 48, 46, 46), // ✅ Match logo/drawer
            elevation: 0,
            automaticallyImplyLeading: false,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              ),
            ),
          ),
          body: Column(
            children: [
              Container(
                color: Colors.white,
                child: TableCalendar<Task>(
                  firstDay: DateTime.utc(2023, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  eventLoader: (day) => _getTasksForDay(day, _tasksByDate),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  onFormatChanged: (_) {},
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleTextStyle: GoogleFonts.lexend(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: GoogleFonts.lexend(color: Colors.grey[700]),
                    weekendStyle: GoogleFonts.lexend(color: Colors.red[300]),
                  ),
                  calendarStyle: CalendarStyle(
                    selectedDecoration: const BoxDecoration(
                      color: Colors.black, // ✅ Black circle for selected day
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    defaultTextStyle: GoogleFonts.lexend(),
                    weekendTextStyle: GoogleFonts.lexend(color: Colors.red[300]),
                    outsideTextStyle: GoogleFonts.lexend(color: Colors.grey[400]),
                  ),
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, date, tasks) {
                      if (tasks.isNotEmpty) {
                        return Positioned(
                          bottom: 1,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: tasks
                                .take(3)
                                .map((t) => Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 1),
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _priorityColor(t.priority),
                                      ),
                                    ))
                                .toList(),
                          ),
                        );
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _selectedDay == null
                    ? Center(
                        child: Text(
                          'Select a date to view tasks',
                          style: GoogleFonts.lexend(color: Colors.grey[600]),
                        ),
                      )
                    : tasksForSelectedDay.isEmpty
                        ? Center(
                            child: Text(
                              'No task added',
                              style: GoogleFonts.lexend(
                                fontSize: 16,
                                color: Colors.grey[500],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: tasksForSelectedDay.length,
                            itemBuilder: (context, index) {
                              final task = tasksForSelectedDay[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading: Checkbox(
                                    activeColor: Colors.black,
                                    value: task.isCompleted,
                                    onChanged: (value) {
                                      setState(() => task.isCompleted = value!);
                                      taskProvider.updateTask(task);
                                    },
                                  ),
                                  title: Text(
                                    task.title,
                                    style: GoogleFonts.lexend(
                                      fontWeight: FontWeight.bold,
                                      fontSize: settings.taskFontSize,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${task.category} • ${task.priority}',
                                    style: GoogleFonts.lexend(fontSize: settings.taskFontSize - 2),
                                  ),
                                  trailing: task.isOverdue
                                      ? const Icon(Icons.warning, color: Colors.red)
                                      : null,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TaskDetailScreen(
                                        task: task,
                                        taskId: task.id,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
          floatingActionButton: _selectedDay != null
              ? FloatingActionButton(
                  backgroundColor: Colors.black, // ✅ Match professional button style
                  foregroundColor: Colors.white,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddEditTaskScreen(
                          selectedDate: _selectedDay,
                        ),
                      ),
                    );
                  },
                  child: const Icon(Icons.add),
                )
              : null,
        );
      },
    );
  }
}
