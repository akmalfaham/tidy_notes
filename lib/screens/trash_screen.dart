import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/task_provider.dart';
import '../models/task.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  bool selectionMode = false;
  Set<Task> selectedTasks = {};

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final trashedTasks = taskProvider.trashedTasks;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(230, 48, 46, 46),
        elevation: 0,
        title: Text(
          selectionMode ? '${selectedTasks.length} Selected' : 'Trash',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: selectionMode
            ? [
                IconButton(
                  icon: const Icon(Icons.restore),
                  onPressed: () {
                    for (var task in selectedTasks) {
                      taskProvider.restoreTask(task);
                    }
                    setState(() {
                      selectionMode = false;
                      selectedTasks.clear();
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_forever),
                  onPressed: () => _confirmDeleteSelection(taskProvider),
                )
              ]
            : null,
      ),
      body: trashedTasks.isEmpty
          ? Center(
              child: Text(
                'No Trashed Tasks',
                style: GoogleFonts.lexend(fontSize: 18, color: Colors.grey[600]),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: trashedTasks.length,
              itemBuilder: (_, index) {
                final task = trashedTasks[index];
                final isSelected = selectedTasks.contains(task);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: selectionMode
                        ? Checkbox(
                            value: isSelected,
                            activeColor: Colors.black,
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  selectedTasks.add(task);
                                } else {
                                  selectedTasks.remove(task);
                                }
                              });
                            },
                          )
                        : null,
                    title: Text(
                      task.title,
                      style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    subtitle: Text(
                      task.category,
                      style: GoogleFonts.lexend(color: Colors.grey[600], fontSize: 12),
                    ),
                    trailing: selectionMode && isSelected 
                        ? const Icon(Icons.check_circle, color: Colors.blue)
                        : null,
                    onLongPress: () {
                      setState(() {
                        selectionMode = true;
                        selectedTasks.add(task);
                      });
                    },
                    onTap: selectionMode
                        ? () {
                            setState(() {
                              if (isSelected) {
                                selectedTasks.remove(task);
                              } else {
                                selectedTasks.add(task);
                              }
                            });
                          }
                        : null,
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmDeleteSelection(TaskProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete ${selectedTasks.length} tasks permanently?', style: GoogleFonts.lexend()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: GoogleFonts.lexend(color: Colors.red, fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (confirm == true) {
      for (var task in selectedTasks) {
        provider.permanentlyDeleteTask(task);
      }
      setState(() {
        selectionMode = false;
        selectedTasks.clear();
      });
    }
  }
}
