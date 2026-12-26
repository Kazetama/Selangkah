/// Suasana hati / perasaan progres saat check-in harian.
enum DailyMood {
  great,
  good,
  okay,
  tired;

  String get label {
    switch (this) {
      case DailyMood.great:
        return 'Luar Biasa';
      case DailyMood.good:
        return 'Baik';
      case DailyMood.okay:
        return 'Lumayan';
      case DailyMood.tired:
        return 'Lelah';
    }
  }

  static DailyMood? fromName(String? value) {
    if (value == null) return null;
    for (final mood in DailyMood.values) {
      if (mood.name == value) return mood;
    }
    return null;
  }
}

/// Aktivitas spesifik yang dilakukan pengguna pada suatu hari
/// (misal: "Daftar gym pertama kali", "Lari pagi 3 km").
class DailyActivity {
  final String id;
  final String title;
  final DateTime createdAt;
  final String? wishlistId;

  const DailyActivity({
    required this.id,
    required this.title,
    required this.createdAt,
    this.wishlistId,
  });

  DailyActivity copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    String? wishlistId,
    bool clearWishlistId = false,
  }) {
    return DailyActivity(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      wishlistId: clearWishlistId ? null : (wishlistId ?? this.wishlistId),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'wishlistId': wishlistId,
    };
  }

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    return DailyActivity(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      wishlistId: json['wishlistId'] as String?,
    );
  }
}

/// Catatan riwayat permanen untuk satu hari tertentu (Hari ke-1, Hari ke-2, dst.).
class DailyLog {
  /// Format YYYY-MM-DD (tanggal kalender lokal).
  final String dateKey;

  /// ID habit yang diselesaikan pada tanggal ini.
  final List<String> completedHabitIds;

  /// Snapshot judul habit `{habitId: title}` agar riwayat tetap terbaca
  /// meski habit diubah atau dihapus di kemudian hari.
  final Map<String, String> completedHabitSnapshots;

  /// Daftar aktivitas bebas yang dicatat pada hari ini.
  final List<DailyActivity> activities;

  /// Refleksi check-in harian ("Gimana progresmu hari ini?").
  final String reflection;

  /// Mood saat check-in harian (opsional).
  final DailyMood? mood;

  final DateTime updatedAt;

  const DailyLog({
    required this.dateKey,
    this.completedHabitIds = const [],
    this.completedHabitSnapshots = const {},
    this.activities = const [],
    this.reflection = '',
    this.mood,
    required this.updatedAt,
  });

  factory DailyLog.empty(String dateKey, {DateTime? now}) {
    return DailyLog(
      dateKey: dateKey,
      updatedAt: now ?? DateTime.now(),
    );
  }

  /// Apakah hari ini memiliki progres nyata (habit selesai, aktivitas, atau refleksi).
  bool get hasProgress =>
      completedHabitIds.isNotEmpty ||
      activities.isNotEmpty ||
      reflection.trim().isNotEmpty;

  /// Total butir progres pada hari ini (habit selesai + aktivitas tercatat).
  int get totalActions => completedHabitIds.length + activities.length;

  bool isHabitCompleted(String habitId) => completedHabitIds.contains(habitId);

  DailyLog copyWith({
    String? dateKey,
    List<String>? completedHabitIds,
    Map<String, String>? completedHabitSnapshots,
    List<DailyActivity>? activities,
    String? reflection,
    DailyMood? mood,
    bool clearMood = false,
    DateTime? updatedAt,
  }) {
    return DailyLog(
      dateKey: dateKey ?? this.dateKey,
      completedHabitIds: completedHabitIds ?? this.completedHabitIds,
      completedHabitSnapshots:
          completedHabitSnapshots ?? this.completedHabitSnapshots,
      activities: activities ?? this.activities,
      reflection: reflection ?? this.reflection,
      mood: clearMood ? null : (mood ?? this.mood),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dateKey': dateKey,
      'completedHabitIds': completedHabitIds,
      'completedHabitSnapshots': completedHabitSnapshots,
      'activities': activities.map((a) => a.toJson()).toList(),
      'reflection': reflection,
      'mood': mood?.name,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    final rawIds = (json['completedHabitIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toSet()
            .toList() ??
        <String>[];

    final rawSnapshots =
        (json['completedHabitSnapshots'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, value.toString()),
            ) ??
            <String, String>{};

    final rawActivities = (json['activities'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(DailyActivity.fromJson)
            .toList() ??
        <DailyActivity>[];

    return DailyLog(
      dateKey: json['dateKey']?.toString() ?? '',
      completedHabitIds: rawIds,
      completedHabitSnapshots: rawSnapshots,
      activities: rawActivities,
      reflection: json['reflection'] as String? ?? '',
      mood: DailyMood.fromName(json['mood'] as String?),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
