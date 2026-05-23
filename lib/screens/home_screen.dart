// ignore_for_file: deprecated_member_use, non_constant_identifier_names, unused_local_variable

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/task_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../models/task.dart';
import 'add_edit_task_screen.dart';
import 'archieved_screen.dart';
import 'calendar_screen.dart';
import 'settings_screen.dart';
import 'task_details_screen.dart';
import 'template_screen.dart';
import 'favorites_screen.dart';
import 'trash_screen.dart';
import 'faq_screen.dart'; // ✅ Added FAQ screen

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  
  List<String> get _categories {
    final settings = context.watch<SettingsProvider>();
    return settings.categories.keys.toList();
  }

  String? _selectedCategory;
  String? _selectedPriority;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      
      taskProvider.fetchTasks();
      // ✅ Sync global reminder state to provider
      taskProvider.setRemindersEnabled(settings.remindersEnabled);
    });
  }

  /// ---------------- Navigation ----------------
  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    
    setState(() {
      _selectedIndex = index;
    });

    // 🔄 Alarms are handled by TaskProvider and specialized toggles.
  }

  /// ---------------- Reminders ----------------
  void _showReminderDialog() {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          settings.remindersEnabled ? 'Reminders are ON' : 'Reminders are OFF',
          style: GoogleFonts.lexend(fontWeight: FontWeight.bold),
        ),
        content: Text(
          settings.remindersEnabled 
            ? 'Would you like to disable all task reminders?' 
            : 'Would you like to enable reminders for tasks at their individual due times?',
          style: GoogleFonts.lexend(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final newState = !settings.remindersEnabled;
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              
              // 1️⃣ Update Settings
              settings.toggleReminders(newState);
              
              // 2️⃣ Sync to TaskProvider
              taskProvider.setRemindersEnabled(newState);
              
              if (newState) {
                // 🚩 Request system-level permissions before scheduling
                await NotificationService.requestPermissions();
                await taskProvider.rescheduleAllAlarms();
                
                if (mounted) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('Reminders enabled and tasks scheduled!', style: GoogleFonts.lexend()),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } else {
                await taskProvider.cancelAllAlarms();
                if (mounted) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('All reminders disabled and cleared', style: GoogleFonts.lexend()),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              }
            },
            child: Text(
              settings.remindersEnabled ? 'Disable' : 'Enable',
              style: GoogleFonts.lexend(
                color: settings.remindersEnabled ? Colors.red : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ---------------- Category & Priority ----------------
  void _showCategoryDialog() {
    final settings = context.read<SettingsProvider>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: Column(
          children: [
            Text('Select Category', style: GoogleFonts.lexend(fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 8),
            Container(height: 2, width: 40, decoration: BoxDecoration(color: const Color(0xFF6C63FF), borderRadius: BorderRadius.circular(2))),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
            child: ListView(
              shrinkWrap: true,
              children: [
                ...settings.categories.entries.map((entry) {
                  final category = entry.key;
                  final color = entry.value;
                  final isSelected = _selectedCategory == category;
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.05) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isSelected ? color.withOpacity(0.3) : Colors.grey[200]!),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      title: Text(
                        category,
                        style: GoogleFonts.lexend(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? color : Colors.black87,
                        ),
                      ),
                      trailing: isSelected ? Icon(Icons.check_circle, color: color, size: 20) : null,
                      onTap: () {
                        setState(() {
                          _selectedCategory = category;
                        });
                        Navigator.pop(context);
                        _showPriorityDialog(category);
                      },
                    ),
                  );
                }),
                const Divider(height: 32),
                ListTile(
                  dense: true,
                  title: Text('Clear Filters', style: GoogleFonts.lexend(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  leading: const Icon(Icons.filter_alt_off_outlined, color: Colors.redAccent, size: 20),
                  onTap: () {
                    setState(() {
                      _selectedCategory = null;
                      _selectedPriority = null;
                    });
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey[600], fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showPriorityDialog(String category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Select priority for $category', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['High', 'Medium', 'Low'].map((priority) {
            return ListTile(
              title: Text(priority, style: GoogleFonts.lexend()),
              leading: Radio<String>(
                value: priority,
                groupValue: _selectedPriority,
                activeColor: Colors.black,
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = category;
                    _selectedPriority = value;
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Showing $category - $value priority tasks', style: GoogleFonts.lexend())));
                },
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedCategory = null;
                _selectedPriority = null;
              });
              Navigator.pop(context);
            },
            child: Text('Clear Filter', style: GoogleFonts.lexend(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  List<Task> _getFilteredTasks(List<Task> allTasks) {
    final settings = context.watch<SettingsProvider>();
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);

    final activeTasks = List<Task>.from(allTasks);
    final archivedTasks = settings.showArchivedTasks ? List<Task>.from(taskProvider.archivedTasks) : <Task>[];

    List<Task> filterList(List<Task> tasks) {
      var filtered = tasks;
      if (!settings.showCompletedTasks) {
        filtered = filtered.where((task) => !task.isCompleted).toList();
      }
      if (_searchController.text.isNotEmpty) {
        filtered = filtered.where((task) => task.title.toLowerCase().contains(_searchController.text.toLowerCase())).toList();
      }
      if (_selectedCategory != null && _selectedPriority != null) {
        filtered = filtered.where((task) => task.category == _selectedCategory && task.priority.toLowerCase() == _selectedPriority!.toLowerCase()).toList();
      } else if (_selectedCategory != null) {
        filtered = filtered.where((task) => task.category == _selectedCategory).toList();
      }
      return filtered;
    }

    final filteredActive = filterList(activeTasks);
    final filteredArchived = filterList(archivedTasks);

    int compareBySetting(Task a, Task b) {
      switch (settings.defaultSort) {
        case 'date':
          final aDate = a.dueDate ?? a.createdAt;
          final bDate = b.dueDate ?? b.createdAt;
          return aDate.compareTo(bDate);
        case 'category':
          return a.category.toLowerCase().compareTo(b.category.toLowerCase());
        case 'priority':
        default:
          int weight(String p) {
            switch (p.toLowerCase()) {
              case 'high':
                return 3;
              case 'medium':
                return 2;
              case 'low':
                return 1;
              default:
                return 0;
            }
          }
          return weight(b.priority).compareTo(weight(a.priority));
      }
    }

    filteredActive.sort(compareBySetting);
    filteredArchived.sort(compareBySetting);

    return [...filteredActive, ...filteredArchived];
  }

  /// ---------------- Task Functions ----------------
  void _editTask(TaskProvider provider, Task task) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditTaskScreen(task: task))).then((_) => setState(() {}));
  }

  void _deleteTask(TaskProvider provider, Task task) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete Task', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this task?', style: GoogleFonts.lexend()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              provider.moveToTrash(task);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Task moved to Trash', style: GoogleFonts.lexend()),
                  action: SnackBarAction(label: 'Undo', onPressed: () => provider.restoreTask(task)),
                ),
              );
            },
            child: Text('Delete', style: GoogleFonts.lexend(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _toggleFavorite(TaskProvider provider, Task task) {
    final wasFavorite = task.isFavorite;
    task.isFavorite = !task.isFavorite;
    provider.updateTask(task);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(task.isFavorite ? 'Added to favorites' : 'Removed from favorites', style: GoogleFonts.lexend()),
        action: SnackBarAction(label: 'Undo', onPressed: () {
          task.isFavorite = wasFavorite;
          provider.updateTask(task);
        }),
      ),
    );
  }

  void _toggleArchive(TaskProvider provider, Task task) {
    final wasArchived = task.isArchived;
    task.isArchived = !task.isArchived;
    provider.updateTask(task);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(task.isArchived ? 'Archived' : 'Unarchived', style: GoogleFonts.lexend()),
        action: SnackBarAction(label: 'Undo', onPressed: () {
          task.isArchived = wasArchived;
          provider.updateTask(task);
        }),
      ),
    );
  }

  void _showTaskShareDialog(Task task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Share Task', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Do you want to convert it to PDF?', style: GoogleFonts.lexend()),
            const SizedBox(height: 10),
            Text('Task: ${task.title}\nCategory: ${task.category}\nDue: ${task.dueDate?.toLocal().toString().split(' ')[0] ?? 'No due date'}', style: GoogleFonts.lexend(fontSize: 14)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Share.share('Task: ${task.title}\nCategory: ${task.category}\nDue: ${task.dueDate?.toLocal().toString().split(' ')[0] ?? 'No due date'}', subject: 'Share Task from Tidy Notes');
            },
            child: Text('No', style: GoogleFonts.lexend(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Share.share('PDF Generated: Task: ${task.title}\nCategory: ${task.category}\nDue: ${task.dueDate?.toLocal().toString().split(' ')[0] ?? 'No due date'}', subject: 'Share Task from Tidy Notes');
            },
            child: Text('Yes', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _shareApp() {
    const playStoreLink = 'https://play.google.com/store/apps/details?id=com.example.tidy_notes';
    Share.share('Check out Tidy Notes! Great task manager app!\n$playStoreLink');
  }

  /// ---------------- Build Home Body ----------------
  Widget _buildHomeContent() {
    return Consumer<TaskProvider>(
      builder: (context, taskProvider, _) {
        final activeTasks = _getFilteredTasks(taskProvider.tasks);
        final totalTasks = activeTasks.length;
        final completedTasks = activeTasks.where((t) => t.isCompleted).length;
        final pendingTasks = totalTasks - completedTasks;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() {}),
                  style: GoogleFonts.lexend(),
                  decoration: InputDecoration(
                    hintText: 'Search tasks...',
                    hintStyle: GoogleFonts.lexend(color: Colors.grey[400]),
                    prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
            ),
            // Summary Cards
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: Row(
                children: [
                  Expanded(child: _buildSummaryCard('Total', totalTasks, Icons.list_alt, Colors.blue)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSummaryCard('Done', completedTasks, Icons.check_circle, Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSummaryCard('Pending', pendingTasks, Icons.pending_actions, Colors.red)),
                ],
              ),
            ),
            if (context.watch<SettingsProvider>().showArchivedTasks && activeTasks.any((task) => task.isArchived))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.yellow[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${activeTasks.where((task) => task.isArchived).length} archived task(s) shown',
                        style: GoogleFonts.lexend(fontSize: 12, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            // Category Chips
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ..._categories.map((category) {
                    final color = context.watch<SettingsProvider>().categories[category] ?? Colors.grey;
                    final isSelected = _selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: FilterChip(
                        label: Text(category),
                        labelStyle: GoogleFonts.lexend(
                          color: isSelected ? Colors.white : color.withOpacity(0.9),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setState(() {
                          _selectedCategory = isSelected ? null : category;
                          _selectedPriority = null;
                        }),
                        backgroundColor: color.withOpacity(0.1),
                        selectedColor: color,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: isSelected ? color : color.withOpacity(0.3), width: 1),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            // Task List
            const SizedBox(height: 8),
            Expanded(
              child: activeTasks.isEmpty
                  ? Center(child: Text('No tasks found!', style: GoogleFonts.lexend(fontSize: 16, color: Colors.grey[600])))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: activeTasks.length,
                      itemBuilder: (context, index) {
                        final task = activeTasks[index];
                        final categoryColor = context.watch<SettingsProvider>().categories[task.category] ?? Colors.grey;
                        final settings = context.watch<SettingsProvider>();
                        final showArchivedHeader = task.isArchived && (index == 0 || !activeTasks[index - 1].isArchived);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showArchivedHeader)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Archived Tasks',
                                        style: GoogleFonts.lexend(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: task.isArchived ? Colors.grey[100] : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: task.isArchived ? Border.all(color: Colors.grey[300]!, width: 1) : null,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(task.isArchived ? 0.03 : 0.06),
                                    blurRadius: 15,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: BorderSide(color: categoryColor, width: 6),
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task, taskId: task.id!))),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(12, 16, 16, 16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Transform.scale(
                                                  scale: 1.1,
                                                  child: Checkbox(
                                                    value: task.isCompleted,
                                                    activeColor: Colors.black,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                                    onChanged: (val) => setState(() {
                                                      task.isCompleted = val ?? false;
                                                      taskProvider.updateTask(task);
                                                    }),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        task.title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: GoogleFonts.lexend(
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: settings.taskFontSize + 2, // Bit big as requested
                                                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                                          color: task.isCompleted ? Colors.grey[400] : Colors.black87,
                                                        ),
                                                      ),
                                                      if (task.isArchived)
                                                        Padding(
                                                          padding: const EdgeInsets.only(top: 4),
                                                          child: Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                            decoration: BoxDecoration(
                                                              color: Colors.grey[200],
                                                              borderRadius: BorderRadius.circular(8),
                                                            ),
                                                            child: Text(
                                                              'Archived',
                                                              style: GoogleFonts.lexend(
                                                                fontSize: 10,
                                                                fontWeight: FontWeight.w700,
                                                                color: Colors.black87,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.edit_outlined, size: 22, color: Colors.black87),
                                                  onPressed: () => _editTask(taskProvider, task),
                                                  visualDensity: VisualDensity.compact,
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.share_outlined, size: 22, color: Colors.black87),
                                                  onPressed: () => _showTaskShareDialog(task),
                                                  visualDensity: VisualDensity.compact,
                                                ),
                                              ],
                                            ),
                                            if (task.description.isNotEmpty) ...[
                                              Padding(
                                                padding: const EdgeInsets.only(left: 48, bottom: 8),
                                                child: Text(
                                                  task.description,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.lexend(
                                                    fontSize: settings.taskFontSize, // Bit big
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ),
                                            ],
                                            Padding(
                                              padding: const EdgeInsets.only(left: 48, bottom: 8),
                                              child: Row(
                                                children: [
                                                  _buildTaskTag(task.priority, _getPriorityColor(task.priority).withOpacity(0.1), _getPriorityColor(task.priority)),
                                                  const SizedBox(width: 12),
                                                  _buildTaskTag(task.category, categoryColor.withOpacity(0.1), categoryColor),
                                                  const SizedBox(width: 12),
                                                  Text(
                                                    task.dueDate?.toLocal().toString().split(' ')[0] ?? 'No date',
                                                    style: GoogleFonts.lexend(fontSize: 13, color: _getDueDateColor(task), fontWeight: FontWeight.w600),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                _buildActionIcon(task.isFavorite ? Icons.favorite : Icons.favorite_border, task.isFavorite ? Colors.red : Colors.black87, () => _toggleFavorite(taskProvider, task), size: 24),
                                                _buildActionIcon(task.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined, Colors.grey, () => _toggleArchive(taskProvider, task), size: 24),
                                                _buildActionIcon(Icons.delete_outline, Colors.redAccent, () => _deleteTask(taskProvider, task), size: 24),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                  },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActionIcon(IconData icon, Color color, VoidCallback onPressed, {double size = 20}) {
    return IconButton(
      icon: Icon(icon, color: color, size: size),
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildSummaryCard(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value.toString(), style: GoogleFonts.lexend(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          Text(label, style: GoogleFonts.lexend(fontSize: 10, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildTaskTag(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: GoogleFonts.lexend(fontSize: 11, fontWeight: FontWeight.bold, color: textColor)),
    );
  }

  Color _getPriorityColor(String priority) {
    final settings = context.watch<SettingsProvider>();
    if (!settings.showPriorityColors) return Colors.grey;
    if (priority == 'High') return Colors.red;
    if (priority == 'Medium') return Colors.orange;
    return Colors.green;
  }

  Color _getDueDateColor(Task task) {
    if (task.dueDate == null) return Colors.grey;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
    final diff = dueDay.difference(today).inDays;
    if (task.isCompleted) return Colors.grey;
    if (diff <= 0) return Colors.red;
    if (diff <= 2) return Colors.orange;
    return Colors.grey[600]!;
  }

  Widget _buildDrawerItem(BuildContext context, IconData icon, String title, Color color, VoidCallback onTap, {bool isSelected = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? color : Colors.grey[700], size: 22),
        title: Text(
          title,
          style: GoogleFonts.lexend(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? color : Colors.grey[800],
            fontSize: 15,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: _selectedIndex == 0 ? AppBar(
        backgroundColor: const Color(0xFF1E1E2C), // Updated to match Get Started theme
        elevation: 0,
        leading: Builder(builder: (context) => IconButton(icon: const Icon(Icons.menu, color: Colors.white), onPressed: () => Scaffold.of(context).openDrawer())),
        title: Text('TIDY Notes', style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 22)),
      ) : null,
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // -------------------- PREMIUM DRAWER HEADER --------------------
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 60, bottom: 30, left: 24, right: 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1E1E2C), Color(0xFF3F3D56)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.note_alt_rounded, color: Colors.white, size: 30),
                        ),
                        const SizedBox(height: 20),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.lexend(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                            children: const [
                              TextSpan(text: 'TIDY '),
                              TextSpan(text: 'Notes', style: TextStyle(color: Color(0xFF6C63FF))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your Daily Task Manager',
                          style: GoogleFonts.dancingScript(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 12),

                  // -------------------- MAIN ITEMS --------------------
                  _buildDrawerItem(context, Icons.home_rounded, 'All Tasks', Colors.blue, () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedCategory = null;
                      _selectedIndex = 0;
                    });
                  }, isSelected: _selectedCategory == null && _selectedIndex == 0),
                  
                  _buildDrawerItem(context, Icons.alarm_rounded, 'Reminder', Colors.blue, () {
                    Navigator.pop(context);
                    _showReminderDialog();
                  }),

                  _buildDrawerItem(context, Icons.favorite_rounded, 'Favorites', Colors.red, () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen()));
                  }),
                  
                  _buildDrawerItem(context, Icons.archive_rounded, 'Archived', Colors.blueGrey, () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ArchivedScreen()));
                  }),

                  _buildDrawerItem(context, Icons.category_rounded, 'Category', Colors.orange, () {
                    Navigator.pop(context);
                    _showCategoryDialog();
                  }),

                  _buildDrawerItem(context, Icons.delete_rounded, 'Trash', Colors.red, () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const TrashScreen()));
                  }),

                  _buildDrawerItem(context, Icons.help_outline_rounded, 'FAQ', Colors.blueAccent, () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FAQScreen()));
                  }),

                  const Divider(indent: 20, endIndent: 20, height: 32),

                  _buildDrawerItem(context, Icons.share_rounded, 'Share App', Colors.green, () {
                    Navigator.pop(context);
                    _shareApp();
                  }),
                ],
              ),
            ),
            
            // -------------------- FOOTER --------------------
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                'v1.0.0',
                style: GoogleFonts.lexend(
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeContent(),
          const CalendarScreen(),
          TemplateScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedLabelStyle: GoogleFonts.lexend(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: GoogleFonts.lexend(fontSize: 11),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), activeIcon: Icon(Icons.calendar_month), label: 'Calendar'),
          BottomNavigationBarItem(icon: Icon(Icons.style_outlined), activeIcon: Icon(Icons.style), label: 'Templates'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), activeIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      floatingActionButton: _selectedIndex == 0 ? FloatingActionButton(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditTaskScreen())).then((_) => setState(() {}));
        },
      ) : null,
    );
  }
}
