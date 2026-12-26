import 'habit_category.dart';

export 'habit_category.dart';

/// Representasi satu kebiasaan harian (habit) yang mendukung perubahan pengguna.
class HabitStep {
  static const List<int> allDays = [1, 2, 3, 4, 5, 6, 7];

  final String id;
  final String title;
  final HabitCategory category;

  /// Menggunakan standar DateTime.weekday: 1 (Senin) .. 7 (Minggu).
  final List<int> activeDays;

  /// Opsional: menautkan kebiasaan ini ke salah satu Wishlist impian.
  final String? wishlistId;
  final DateTime createdAt;

  const HabitStep({
    required this.id,
    required this.title,
    this.category = HabitCategory.general,
    this.activeDays = allDays,
    this.wishlistId,
    required this.createdAt,
  });

  List<int> get normalizedDays {
    final unique = activeDays.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();
    return unique.isEmpty ? List<int>.from(allDays) : unique;
  }

  bool get isEveryDay => normalizedDays.length == 7;

  bool isScheduledForDate(DateTime date) {
    return normalizedDays.contains(date.weekday);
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
    return normalizedDays
        .map((d) => dayNames[d] ?? '')
        .where((s) => s.isNotEmpty)
        .join(', ');
  }

  HabitStep copyWith({
    String? id,
    String? title,
    HabitCategory? category,
    List<int>? activeDays,
    String? wishlistId,
    bool clearWishlistId = false,
    DateTime? createdAt,
  }) {
    return HabitStep(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      activeDays: activeDays ?? this.activeDays,
      wishlistId: clearWishlistId ? null : (wishlistId ?? this.wishlistId),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'activeDays': normalizedDays,
      'wishlistId': wishlistId,
      'createdAt': createdAt.toIso8601String(),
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
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      category: HabitCategory.fromName(json['category'] as String?),
      activeDays: rawDays.isEmpty ? List<int>.from(allDays) : rawDays,
      wishlistId: json['wishlistId'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
