import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/task_provider.dart';
import '../models/task.dart';
import 'task_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(230, 48, 46, 46),
        elevation: 0,
        title: Text(
          'Favorites',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, provider, _) {
          final favorites = provider.favoriteTasks;
          if (favorites.isEmpty) {
            return Center(
              child: Text(
                'No favorite tasks',
                style: GoogleFonts.lexend(fontSize: 18, color: Colors.grey[600]),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final Task task = favorites[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    task.title,
                    style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  subtitle: Text(
                    '${task.category} • ${task.priority}',
                    style: GoogleFonts.lexend(color: Colors.grey[600], fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.red),
                    onPressed: () {
                      provider.removeFromFavorites(task);
                    },
                  ),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task, taskId: task.id ?? 0))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
