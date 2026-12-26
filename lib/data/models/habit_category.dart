/// Kategori perubahan hidup dan kebiasaan pada aplikasi Selangkah.
enum HabitCategory {
  fitness,
  health,
  learning,
  mindfulness,
  career,
  general;

  String get label {
    switch (this) {
      case HabitCategory.fitness:
        return 'Olahraga';
      case HabitCategory.health:
        return 'Kesehatan';
      case HabitCategory.learning:
        return 'Belajar';
      case HabitCategory.mindfulness:
        return 'Ketenangan';
      case HabitCategory.career:
        return 'Karier';
      case HabitCategory.general:
        return 'Umum';
    }
  }

  /// Mendukung migrasi dari nama kategori versi lama (gym, meal, sleep).
  static HabitCategory fromName(String? value) {
    switch (value) {
      case 'gym':
      case 'fitness':
        return HabitCategory.fitness;
      case 'meal':
      case 'sleep':
      case 'health':
        return HabitCategory.health;
      case 'learning':
        return HabitCategory.learning;
      case 'mindfulness':
        return HabitCategory.mindfulness;
      case 'career':
        return HabitCategory.career;
      case 'general':
      default:
        return HabitCategory.general;
    }
  }
}
