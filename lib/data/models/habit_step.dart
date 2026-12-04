/// Kategori langkah/habit harian pada aplikasi Selangkah.
enum HabitCategory {
  gym,
  meal,
  sleep,
  general;

  String get label {
    switch (this) {
      case HabitCategory.gym:
        return 'Gym';
      case HabitCategory.meal:
        return 'Makan';
      case HabitCategory.sleep:
        return 'Tidur';
      case HabitCategory.general:
        return 'Umum';
    }
  }

  static HabitCategory fromName(String? value) {
    return HabitCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => HabitCategory.general,
    );
  }
}

/// Representasi satu langkah kebiasaan harian beserta jadwal pengingatnya.
class HabitStep {
  static const List<int> allDays = [1, 2, 3, 4, 5, 6, 7];

  final String id;
  final int notificationId;
  final String title;
  final HabitCategory category;
  final int hour;
  final int minute;

  /// Menggunakan standar DateTime.weekday: 1 (Senin) .. 7 (Minggu).
  final List<int> activeDays;
  final bool notificationsEnabled;
  final bool isCompletedToday;

  const HabitStep({
    required this.id,
    required this.notificationId,
    required this.title,
    required this.category,
    required this.hour,
    required this.minute,
    this.activeDays = allDays,
    this.notificationsEnabled = true,
    this.isCompletedToday = false,
  });

  bool get isEveryDay => activeDays.length == 7;

  bool isScheduledForDate(DateTime date) {
    return activeDays.contains(date.weekday);
  }

  String get formattedTime {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get scheduleLabel {
    if (isEveryDay) return 'Setiap Hari';
    const dayNames = {
      DateTime.monday: 'Sen',
      DateTime.tuesday: 'Sel',
      DateTime.wednesday: 'Rab',
      DateTime.thursday: 'Kam',
      DateTime.friday: 'Jum',
      DateTime.saturday: 'Sab',
      DateTime.sunday: 'Min',
    };
    final sorted = [...activeDays]..sort();
    return sorted.map((d) => dayNames[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }

  HabitStep copyWith({
    String? id,
    int? notificationId,
    String? title,
    HabitCategory? category,
    int? hour,
    int? minute,
    List<int>? activeDays,
    bool? notificationsEnabled,
    bool? isCompletedToday,
  }) {
    return HabitStep(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      category: category ?? this.category,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      activeDays: activeDays ?? this.activeDays,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'notificationId': notificationId,
      'title': title,
      'category': category.name,
      'hour': hour,
      'minute': minute,
      'activeDays': activeDays,
      'notificationsEnabled': notificationsEnabled,
      'isCompletedToday': isCompletedToday,
    };
  }

  factory HabitStep.fromJson(Map<String, dynamic> json) {
    final rawDays = (json['activeDays'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList() ??
        List<int>.from(allDays);
    rawDays.sort();

    return HabitStep(
      id: json['id'] as String,
      notificationId: (json['notificationId'] as num?)?.toInt() ?? 1000,
      title: json['title'] as String? ?? '',
      category: HabitCategory.fromName(json['category'] as String?),
      hour: (json['hour'] as num?)?.toInt() ?? 7,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      activeDays: rawDays.isEmpty ? List<int>.from(allDays) : rawDays,
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      isCompletedToday: json['isCompletedToday'] as bool? ?? false,
    );
  }
}
