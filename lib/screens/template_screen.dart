// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // ✅ Added for premium fonts
import 'package:url_launcher/url_launcher.dart';

import 'home_screen.dart';

class OnlineTemplate {
  final String name;
  final double rating;
  final int users;
  final String url;

  OnlineTemplate({
    required this.name,
    required this.rating,
    required this.users,
    required this.url,
  });
}

class TemplateScreen extends StatelessWidget {
  TemplateScreen({super.key});

  final List<OnlineTemplate> templates = [
    OnlineTemplate(
      name: 'Daily Planner Template',
      rating: 4.6,
      users: 12000,
      url: 'https://thegoodocs.com/planner-templates/daily-planner-free-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Daily Task Planner',
      rating: 4.8,
      users: 18500,
      url: 'https://thegoodocs.com/planner-templates/planner-0001-free-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Master Task List Template',
      rating: 4.5,
      users: 15000,
      url: 'https://docsslidessheets.com/google-docs/master-task-list/',
    ),
    OnlineTemplate(
      name: 'Weekly Planner Template',
      rating: 4.7,
      users: 14000,
      url: 'https://gdoc.io/planner-templates/weekly-planner-free-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Weekly To‑Do List',
      rating: 4.5,
      users: 9800,
      url: 'https://gdoc.io/planner-templates/weekly-to-do-list-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Travel Itinerary Template',
      rating: 4.7,
      users: 14300,
      url: 'https://amp.gdoc.io/itinerary-templates/travel-itinerary-free-google-docs-template/',
    ),
    OnlineTemplate(
      name: 'Project Planner Checklist',
      rating: 4.9,
      users: 22100,
      url: 'https://gdoc.io/planner-templates/task-tracker-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Day Planner Template',
      rating: 4.4,
      users: 7600,
      url: 'https://gdoc.io/planner-templates/day-planner-free-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Weekly Menu Planner',
      rating: 4.7,
      users: 11200,
      url: 'https://gdoc.io/planner-templates/weekly-menu-planner-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Fitness & Habit Tracker',
      rating: 4.6,
      users: 15800,
      url: 'https://gdoc.io/planner-templates/habit-tracker-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Meal Planner Template',
      rating: 4.5,
      users: 9400,
      url: 'https://gdoc.io/planner-templates/meal-planner-google-docs-template.php',
    ),
    OnlineTemplate(
      name: 'Study Plan Template',
      rating: 4.8,
      users: 13000,
      url: 'https://gdoc.io/planner-templates/study-planner-google-docs-template.php',
    ),
  ];

  /// 🔹 FIXED: Robust URL launcher
  Future<void> _openTemplate(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        // Fallback to platform default
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('Failed to launch $url: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open the template link.', style: GoogleFonts.lexend()),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildStars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < rating.round() ? Icons.star : Icons.star_border,
          size: 14,
          color: Colors.amber,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], // ✅ Professional light gray background
      appBar: AppBar(
        title: Text(
          'Templates',
          style: GoogleFonts.lexend(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(230, 48, 46, 46), // ✅ Match logo/drawer
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (context) => const HomeScreen())),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.builder(
          itemCount: templates.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, index) {
            final template = templates[index];
            return InkWell(
              onTap: () => _openTemplate(context, template.url),
              borderRadius: BorderRadius.circular(16),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            template.name,
                            style: GoogleFonts.lexend(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          _buildStars(template.rating),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${template.users} users',
                            style: GoogleFonts.lexend(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'View',
                                style: GoogleFonts.lexend(
                                  color: Colors.blue[700],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.open_in_new, size: 14, color: Colors.blue[700]),
                            ],
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
