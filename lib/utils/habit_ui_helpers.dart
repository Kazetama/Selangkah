import 'package:flutter/material.dart';

import '../data/models/habit_step.dart';

/// Helper bersama untuk warna, ikon kategori, dan format tanggal.
class HabitUiHelpers {
  static Color categoryColor(HabitCategory category) {
    switch (category) {
      case HabitCategory.gym:
        return Colors.orange;
      case HabitCategory.meal:
        return Colors.green;
      case HabitCategory.sleep:
        return Colors.indigo;
      case HabitCategory.general:
        return Colors.teal;
    }
  }

  static IconData categoryIcon(HabitCategory category) {
    switch (category) {
      case HabitCategory.gym:
        return Icons.fitness_center;
      case HabitCategory.meal:
        return Icons.restaurant;
      case HabitCategory.sleep:
        return Icons.bedtime;
      case HabitCategory.general:
        return Icons.check_circle_outline;
    }
  }

  static String formatMonthYear(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  static String formatNoteDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $h:$min';
  }
}
