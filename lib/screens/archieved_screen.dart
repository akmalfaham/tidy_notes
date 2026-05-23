import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/task_provider.dart';
import 'task_details_screen.dart';

class ArchivedScreen extends StatefulWidget {
  const ArchivedScreen({super.key});

  @override
  State<ArchivedScreen> createState() => _ArchivedScreenState();
}

class _ArchivedScreenState extends State<ArchivedScreen> {
  bool selectionMode = false;
  final Set<int> selectedTaskIds = {};

  void _toggleSelection(int id) {
    setState(() {
      if (selectedTaskIds.contains(id)) {
        selectedTaskIds.remove(id);
        if (selectedTaskIds.isEmpty) selectionMode = false;
      } else {
        selectedTaskIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(230, 48, 46, 46),
        elevation: 0,
        title: Text(
          selectionMode ? '${selectedTaskIds.length} Selected' : 'Archived Tasks',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: selectionMode 
          ? IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                selectionMode = false;
                selectedTaskIds.clear();
              }),
            )
          : null,
        actions: selectionMode 
          ? [
              IconButton(
                icon: const Icon(Icons.unarchive, color: Colors.greenAccent),
                tooltip: 'Unarchive Selected',
                onPressed: () async {
                  final provider = Provider.of<TaskProvider>(context, listen: false);
                  // ✅ Copy IDs to avoid issues if children lists change
                  final idsToProcess = selectedTaskIds.toList();
                  for (var id in idsToProcess) {
                    try {
                      final task = provider.archivedTasks.firstWhere((t) => t.id == id);
                      await provider.updateTask(task..isArchived = false);
                    } catch (e) {
                      debugPrint('Error unarchiving $id: $e');
                    }
                  }
                  setState(() {
                    selectionMode = false;
                    selectedTaskIds.clear();
                  });
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent),
                tooltip: 'Move to Trash',
                onPressed: () async {
                  final provider = Provider.of<TaskProvider>(context, listen: false);
                  final idsToProcess = selectedTaskIds.toList();
                  for (var id in idsToProcess) {
                    try {
                      final task = provider.archivedTasks.firstWhere((t) => t.id == id);
                      await provider.moveToTrash(task);
                    } catch (e) {
                      debugPrint('Error deleting $id: $e');
                    }
                  }
                  setState(() {
                    selectionMode = false;
                    selectedTaskIds.clear();
                  });
                },
              ),
            ]
          : null,
      ),
      body: Consumer<TaskProvider>(
        builder: (context, provider, _) {
          final archivedTasks = provider.archivedTasks;

          if (archivedTasks.isEmpty) {
            return Center(
              child: Text(
                'No archived tasks',
                style: GoogleFonts.lexend(fontSize: 18, color: Colors.grey[600]),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: archivedTasks.length,
            itemBuilder: (context, index) {
              final task = archivedTasks[index];
              final isSelected = selectedTaskIds.contains(task.id);

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue.withValues(alpha: 0.1) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: selectionMode 
                    ? Checkbox(
                        value: isSelected, 
                        onChanged: (_) => _toggleSelection(task.id!),
                        activeColor: Colors.black,
                      )
                    : null,
                  trailing: selectionMode && isSelected 
                    ? const Icon(Icons.check_circle, color: Colors.blue)
                    : null,
                  title: Text(
                    task.title,
                    style: GoogleFonts.lexend(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lexend(color: Colors.grey[600], fontSize: 12),
                  ),
                  onLongPress: () {
                    setState(() {
                      selectionMode = true;
                      selectedTaskIds.add(task.id!);
                    });
                  },
                  onTap: () {
                    if (selectionMode) {
                      _toggleSelection(task.id!);
                    } else {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task, taskId: task.id ?? 0)));
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
