import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:google_fonts/google_fonts.dart'; // ✅ Added for premium fonts

import '../providers/settings_provider.dart';
import 'home_screen.dart';
import '../providers/task_provider.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final taskProvider = context.read<TaskProvider>();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(230, 48, 46, 46),
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Notifications & Reminders'),
          _buildSectionCard([
            SwitchListTile(
              title: Text('Enable Reminders', style: GoogleFonts.lexend()),
              subtitle: Text('Receive full-screen alarms for tasks', style: GoogleFonts.lexend(fontSize: 11)),
              value: settings.remindersEnabled,
              onChanged: (value) async {
                settings.toggleReminders(value);
                taskProvider.setRemindersEnabled(value);
                if (value) {
                  await NotificationService.requestPermissions();
                  await taskProvider.rescheduleAllAlarms();
                  // ✅ Removed the immediate proof-of-work notification to avoid confusion
                } else {
                  await taskProvider.cancelAllAlarms();
                }
              },
              activeColor: Colors.black,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              title: Text('Verify & Test Alarms', style: GoogleFonts.lexend(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text('Run diagnostics and trigger a 10s test alarm', style: GoogleFonts.lexend(fontSize: 11)),
              trailing: const Icon(Icons.bolt, color: Colors.amber),
              onTap: () async {
                await NotificationService.requestPermissions();
                await NotificationService.testScheduledAlarm();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Diagnostics run! 10s test alarm scheduled.', style: GoogleFonts.lexend()),
                      backgroundColor: Colors.blueAccent,
                    ),
                  );
                }
              },
            ),
          ]),

          _buildSectionHeader('Priority Visualization'),
          _buildSectionCard([
            SwitchListTile(
              title: Text('Show Priority Colors', style: GoogleFonts.lexend()),
              value: settings.showPriorityColors,
              onChanged: settings.togglePriorityColors,
              activeColor: Colors.black,
            ),
          ]),

          _buildSectionHeader('Category Management'),
          _buildSectionCard([
            ...settings.categories.entries.map(
              (e) => ListTile(
                title: Text(e.key, style: GoogleFonts.lexend()),
                leading: GestureDetector(
                  onTap: () => _pickCategoryColor(context, settings, e.key),
                  child: CircleAvatar(
                    backgroundColor: e.value,
                    radius: 12,
                    child: const Icon(Icons.color_lens, size: 12, color: Colors.white70),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _editCategoryDialog(
                        context,
                        settings,
                        taskProvider,
                        e.key,
                        e.value,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.redAccent),
                      onPressed: () {
                        settings.deleteCategory(e.key);
                        taskProvider.removeCategory(e.key);
                      },
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: Text('Add Category', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => settings.addCategory(
                    'New Category ${settings.categories.length + 1}',
                    Colors.grey,
                  ),
                ),
              ),
            ),
          ]),

          _buildSectionHeader('Task Display Preferences'),
          _buildSectionCard([
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: DropdownButtonFormField<String>(
                value: settings.defaultSort,
                decoration: InputDecoration(
                  labelText: 'Default Sorting',
                  labelStyle: GoogleFonts.lexend(),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: const [
                  DropdownMenuItem(value: 'priority', child: Text('Priority')),
                  DropdownMenuItem(value: 'date', child: Text('Due Date')),
                  DropdownMenuItem(value: 'category', child: Text('Category')),
                ],
                onChanged: (v) => settings.updateSorting(v!),
              ),
            ),
            SwitchListTile(
              title: Text('Show Completed Tasks', style: GoogleFonts.lexend()),
              value: settings.showCompletedTasks,
              onChanged: settings.toggleCompletedVisibility,
              activeColor: Colors.black,
            ),
            SwitchListTile(
              title: Text('Show Archived Tasks', style: GoogleFonts.lexend()),
              value: settings.showArchivedTasks,
              onChanged: settings.toggleArchivedVisibility,
              activeColor: Colors.black,
            ),
            SwitchListTile(
              title: Text('Enable Archiving', style: GoogleFonts.lexend()),
              value: settings.archivingEnabled,
              onChanged: settings.toggleArchiving,
              activeColor: Colors.black,
            ),
          ]),

          _buildSectionHeader('Appearance'),
          _buildSectionCard([
            ListTile(
              title: Text('Task Font Size', style: GoogleFonts.lexend()),
              subtitle: Slider(
                value: settings.taskFontSize,
                min: 12.0,
                max: 30.0,
                divisions: 18,
                activeColor: Colors.black,
                inactiveColor: Colors.grey[300],
                label: settings.taskFontSize.toStringAsFixed(0),
                onChanged: (value) => settings.updateTaskFontSize(value),
              ),
            ),
          ]),

          _buildSectionHeader('Danger Zone'),
          _buildSectionCard([
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text('Reset App Data', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text('Reset App Data', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
                        content: Text('This cannot be undone. All tasks and settings will be reset.', style: GoogleFonts.lexend()),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey)),
                          ),
                          TextButton(
                            onPressed: () {
                              settings.resetAllSettings();
                              Navigator.pop(context);
                            },
                            child: Text('Reset', style: GoogleFonts.lexend(color: Colors.red, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  /// ✏️ EDIT CATEGORY DIALOG
  void _editCategoryDialog(
    BuildContext context,
    SettingsProvider settings,
    TaskProvider taskProvider,
    String oldName,
    Color color,
  ) {
    String newName = oldName;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit Category', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: TextEditingController(text: oldName),
          autofocus: true,
          style: GoogleFonts.lexend(),
          onChanged: (v) => newName = v,
          decoration: InputDecoration(
            hintText: 'Category name',
            hintStyle: GoogleFonts.lexend(),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              if (newName.isNotEmpty && newName != oldName) {
                settings.deleteCategory(oldName);
                settings.addCategory(newName, color);
                taskProvider.renameCategory(oldName, newName);
              }
              Navigator.pop(context);
            },
            child: Text('Save', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /// 🔹 PICK CATEGORY COLOR
  Future<void> _pickCategoryColor(
      BuildContext context, SettingsProvider settings, String category) async {
    Color selectedColor = settings.categories[category] ?? Colors.grey;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Select Category Color', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: selectedColor,
            onColorChanged: (color) {
              selectedColor = color;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              settings.updateCategoryColor(category, selectedColor);
              Navigator.pop(context);
            },
            child: Text('Save', style: GoogleFonts.lexend(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, top: 24, bottom: 12),
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.lexend(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
            letterSpacing: 1.1,
          ),
        ),
      );

  Widget _buildSectionCard(List<Widget> children) => Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(children: children),
      );
}
