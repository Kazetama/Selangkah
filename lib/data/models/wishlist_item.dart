import 'habit_category.dart';

/// Representasi satu target impian (Wishlist) yang ingin dicapai pengguna.
class WishlistItem {
  final String id;
  final String title;
  final String description;
  final HabitCategory category;
  final DateTime? targetDate;
  final DateTime createdAt;
  final bool isAchieved;
  final DateTime? achievedAt;

  const WishlistItem({
    required this.id,
    required this.title,
    this.description = '',
    this.category = HabitCategory.general,
    this.targetDate,
    required this.createdAt,
    this.isAchieved = false,
    this.achievedAt,
  });

  /// Sisa hari menuju tanggal target berdasarkan tanggal kalender lokal.
  int? daysRemaining({DateTime? now}) {
    final target = targetDate;
    if (target == null) return null;
    final current = now ?? DateTime.now();
    final todayOnly = DateTime(current.year, current.month, current.day);
    final targetOnly = DateTime(target.year, target.month, target.day);
    final diff = targetOnly.difference(todayOnly).inDays;
    return diff < 0 ? 0 : diff;
  }

  WishlistItem copyWith({
    String? id,
    String? title,
    String? description,
    HabitCategory? category,
    DateTime? targetDate,
    bool clearTargetDate = false,
    DateTime? createdAt,
    bool? isAchieved,
    DateTime? achievedAt,
    bool clearAchievedAt = false,
  }) {
    return WishlistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      createdAt: createdAt ?? this.createdAt,
      isAchieved: isAchieved ?? this.isAchieved,
      achievedAt: clearAchievedAt ? null : (achievedAt ?? this.achievedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.name,
      'targetDate': targetDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'isAchieved': isAchieved,
      'achievedAt': achievedAt?.toIso8601String(),
    };
  }

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final rawTarget = json['targetDate'] as String?;
    final rawAchieved = json['achievedAt'] as String?;
    return WishlistItem(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: HabitCategory.fromName(json['category'] as String?),
      targetDate: rawTarget != null ? DateTime.tryParse(rawTarget) : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isAchieved: json['isAchieved'] as bool? ?? false,
      achievedAt: rawAchieved != null ? DateTime.tryParse(rawAchieved) : null,
    );
  }
}
