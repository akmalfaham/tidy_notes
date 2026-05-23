import 'package:flutter/material.dart';
import '../screens/category_screen.dart';

class CategoryChip extends StatelessWidget {
  final String category;

  const CategoryChip({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CategoryScreen(categoryName: category)),
        );
      },
      child: Chip(
        label: Text(category),
        backgroundColor: Colors.blue.shade200,
      ),
    );
  }
}
