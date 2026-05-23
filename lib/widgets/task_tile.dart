import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/task_details_screen.dart';
import '../models/task.dart';

class TaskTile extends StatelessWidget {
  final Task task;
  const TaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    Color priorityColor;
    if (!settings.showPriorityColors) {
      priorityColor = Colors.grey;
    } else {
      switch (task.priority) {
        case 'General':
          priorityColor = Colors.blueGrey;
          break;
        case 'High':
          priorityColor = Colors.red;
          break;
        case 'Medium':
          priorityColor = Colors.orange;
          break;
        default:
          priorityColor = Colors.green;
      }
    }

    return Card(
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task, taskId: 0,)),
          );
        },
        leading: Checkbox(
          value: task.isCompleted,
          activeColor: Colors.black,
          onChanged: (val) {
            final taskProvider = Provider.of<TaskProvider>(context, listen: false);
            task.isCompleted = val ?? false;
            taskProvider.updateTask(task);
          },
        ),
        title: Text(
          task.title,
          style: TextStyle(
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Text('Priority: ${task.priority}'),
        trailing: CircleAvatar(backgroundColor: priorityColor, radius: 8),
      ),
    );
  }
}
