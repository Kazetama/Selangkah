/// Menyimpan pengaturan target wisuda dan pelacakan konsistensi (streak).
class AppSettings {
  static final DateTime defaultGraduationTarget = DateTime(2027, 4, 1);

  final String? nickname;
  final bool hasCompletedOnboarding;
  final DateTime graduationTarget;
  final int currentStreak;
  final int bestStreak;

  /// Format YYYY-MM-DD (tanggal lokal terakhir aplikasi melakukan evaluasi harian).
  final String? lastActiveDate;

  /// Format YYYY-MM-DD (tanggal lokal terakhir pengguna menyelesaikan >= 1 langkah).
  final String? lastCompletedDate;

  /// Menyimpan lastCompletedDate sebelum hari ini untuk mendukung undo centang di hari yang sama.
  final String? previousCompletedDate;

  const AppSettings({
    this.nickname,
    this.hasCompletedOnboarding = false,
    required this.graduationTarget,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.lastActiveDate,
    this.lastCompletedDate,
    this.previousCompletedDate,
  });

  factory AppSettings.initial() {
    return AppSettings(graduationTarget: defaultGraduationTarget);
  }

  AppSettings copyWith({
    String? nickname,
    bool? hasCompletedOnboarding,
    DateTime? graduationTarget,
    int? currentStreak,
    int? bestStreak,
    String? lastActiveDate,
    String? lastCompletedDate,
    bool clearLastCompletedDate = false,
    String? previousCompletedDate,
    bool clearPreviousCompletedDate = false,
  }) {
    return AppSettings(
      nickname: nickname ?? this.nickname,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      graduationTarget: graduationTarget ?? this.graduationTarget,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      previousCompletedDate: clearPreviousCompletedDate
          ? null
          : (previousCompletedDate ?? this.previousCompletedDate),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nickname': nickname,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'graduationTarget': graduationTarget.toIso8601String(),
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'lastActiveDate': lastActiveDate,
      'lastCompletedDate': lastCompletedDate,
      'previousCompletedDate': previousCompletedDate,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      nickname: json['nickname'] as String?,
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
      graduationTarget:
          DateTime.tryParse(json['graduationTarget'] as String? ?? '') ??
              defaultGraduationTarget,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      lastActiveDate: json['lastActiveDate'] as String?,
      lastCompletedDate: json['lastCompletedDate'] as String?,
      previousCompletedDate: json['previousCompletedDate'] as String?,
    );
  }
}
