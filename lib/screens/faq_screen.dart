import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FAQScreen extends StatelessWidget {
  const FAQScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(230, 48, 46, 46),
        elevation: 0,
        title: Text(
          'FAQ',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFAQItem(
            'How do I add a new task?',
            'Tap the "+" button on the bottom right of the Home screen to create a new task.',
          ),
          _buildFAQItem(
            'Can I set reminders for my tasks?',
            'Yes! When adding or editing a task, toggle "Enable Reminder" and set your desired date and time.',
          ),
          _buildFAQItem(
            'How do I delete a task?',
            'Swipe a task or tap the trash icon on the task tile to move it to the Trash. You can permanently delete it from the Trash screen in the drawer.',
          ),
          _buildFAQItem(
            'How do I change my category colors?',
            'Go to Settings from the bottom navigation or drawer, select "Category Management", and tap the edit icon next to a category to pick a new color.',
          ),
          _buildFAQItem(
            'What is the Archive for?',
            'Archiving allows you to hide completed or old tasks from your main list without deleting them. You can view them anytime via the "Archive" option in the drawer.',
          ),
          _buildFAQItem(
            'How do I search for a specific task?',
            'Use the search bar at the top of the Home screen to quickly find any task by its title or description.',
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ExpansionTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          question,
          style: GoogleFonts.lexend(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Colors.black87,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: GoogleFonts.lexend(
                fontSize: 14,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
