import 'package:flutter/material.dart';

/// Colours offered when creating a task.
const List<int> taskColors = [
  0xFF3F51B5, // indigo
  0xFF00897B, // teal
  0xFFEF6C00, // orange
  0xFFC2185B, // pink
  0xFF7B1FA2, // purple
  0xFF1976D2, // blue
  0xFF388E3C, // green
  0xFFD32F2F, // red
  0xFF6D4C41, // brown
  0xFF546E7A, // blue grey
  0xFFF9A825, // amber
  0xFF0097A7, // cyan
];

const Map<String, IconData> taskIcons = {
  'research': Icons.science_outlined,
  'code': Icons.code,
  'business': Icons.business_center_outlined,
  'interview': Icons.record_voice_over_outlined,
  'study': Icons.menu_book_outlined,
  'teaching': Icons.school_outlined,
  'writing': Icons.edit_note,
  'meeting': Icons.groups_outlined,
  'design': Icons.palette_outlined,
  'health': Icons.fitness_center,
  'personal': Icons.person_outline,
  'work': Icons.work_outline,
};

IconData iconFor(String key) => taskIcons[key] ?? Icons.work_outline;
