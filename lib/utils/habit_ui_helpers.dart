import 'package:material_ui/material_ui.dart';

import '../data/models/daily_log.dart';
import '../data/models/habit_category.dart';

/// Helper bersama untuk warna, ikon kategori/mood, dan pemformatan tanggal Indonesia.
class HabitUiHelpers {
  static Color categoryColor(HabitCategory category) {
    switch (category) {
      case HabitCategory.fitness:
        return Colors.deepOrange;
      case HabitCategory.health:
        return Colors.green;
      case HabitCategory.learning:
        return Colors.indigo;
      case HabitCategory.mindfulness:
        return Colors.purple;
      case HabitCategory.career:
        return Colors.blue;
      case HabitCategory.general:
        return Colors.teal;
    }
  }

  static IconData categoryIcon(HabitCategory category) {
    switch (category) {
      case HabitCategory.fitness:
        return Icons.fitness_center;
      case HabitCategory.health:
        return Icons.favorite_outline;
      case HabitCategory.learning:
        return Icons.menu_book_outlined;
      case HabitCategory.mindfulness:
        return Icons.self_improvement;
      case HabitCategory.career:
        return Icons.trending_up;
      case HabitCategory.general:
        return Icons.directions_walk;
    }
  }

  static IconData moodIcon(DailyMood mood) {
    switch (mood) {
      case DailyMood.great:
        return Icons.sentiment_very_satisfied;
      case DailyMood.good:
        return Icons.sentiment_satisfied_alt;
      case DailyMood.okay:
        return Icons.sentiment_neutral;
      case DailyMood.tired:
        return Icons.bedtime_outlined;
    }
  }

  static Color moodColor(DailyMood mood) {
    switch (mood) {
      case DailyMood.great:
        return Colors.teal;
      case DailyMood.good:
        return Colors.green;
      case DailyMood.okay:
        return Colors.amber.shade700;
      case DailyMood.tired:
        return Colors.blueGrey;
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

  static String formatFullDate(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatShortDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }
}
