/// Preferensi tampilan tema aplikasi.
enum AppThemePreference {
  system,
  light,
  dark;

  String get label {
    switch (this) {
      case AppThemePreference.system:
        return 'Ikuti Sistem';
      case AppThemePreference.light:
        return 'Terang';
      case AppThemePreference.dark:
        return 'Gelap';
    }
  }

  static AppThemePreference fromName(String? value) {
    for (final item in AppThemePreference.values) {
      if (item.name == value) return item;
    }
    return AppThemePreference.system;
  }
}

/// Pengaturan profil, tanggal mulai perjalanan (Hari ke-1),
/// serta jadwal pengingat Pagi & Malam.
class AppSettings {
  final String? nickname;
  final bool hasCompletedOnboarding;

  /// Tanggal kalender saat Hari ke-1 perjalanan perubahan dimulai.
  final DateTime journeyStartDate;

  /// Pengingat Pagi: ajakan memulai langkah kecil hari ini.
  final bool morningReminderEnabled;
  final int morningReminderHour;
  final int morningReminderMinute;

  /// Pengingat Malam: check-in "Gimana progresmu hari ini?".
  final bool eveningReminderEnabled;
  final int eveningReminderHour;
  final int eveningReminderMinute;

  final AppThemePreference themePreference;

  const AppSettings({
    this.nickname,
    this.hasCompletedOnboarding = false,
    required this.journeyStartDate,
    this.morningReminderEnabled = true,
    this.morningReminderHour = 7,
    this.morningReminderMinute = 0,
    this.eveningReminderEnabled = true,
    this.eveningReminderHour = 20,
    this.eveningReminderMinute = 0,
    this.themePreference = AppThemePreference.system,
  });

  factory AppSettings.initial({DateTime? now}) {
    final base = now ?? DateTime.now();
    return AppSettings(
      journeyStartDate: DateTime(base.year, base.month, base.day),
    );
  }

  String get formattedMorningTime => _formatTime(
        morningReminderHour,
        morningReminderMinute,
      );

  String get formattedEveningTime => _formatTime(
        eveningReminderHour,
        eveningReminderMinute,
      );

  static String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  AppSettings copyWith({
    String? nickname,
    bool? hasCompletedOnboarding,
    DateTime? journeyStartDate,
    bool? morningReminderEnabled,
    int? morningReminderHour,
    int? morningReminderMinute,
    bool? eveningReminderEnabled,
    int? eveningReminderHour,
    int? eveningReminderMinute,
    AppThemePreference? themePreference,
  }) {
    return AppSettings(
      nickname: nickname ?? this.nickname,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      journeyStartDate: journeyStartDate ?? this.journeyStartDate,
      morningReminderEnabled:
          morningReminderEnabled ?? this.morningReminderEnabled,
      morningReminderHour: morningReminderHour ?? this.morningReminderHour,
      morningReminderMinute:
          morningReminderMinute ?? this.morningReminderMinute,
      eveningReminderEnabled:
          eveningReminderEnabled ?? this.eveningReminderEnabled,
      eveningReminderHour: eveningReminderHour ?? this.eveningReminderHour,
      eveningReminderMinute:
          eveningReminderMinute ?? this.eveningReminderMinute,
      themePreference: themePreference ?? this.themePreference,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nickname': nickname,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'journeyStartDate': journeyStartDate.toIso8601String(),
      'morningReminderEnabled': morningReminderEnabled,
      'morningReminderHour': morningReminderHour,
      'morningReminderMinute': morningReminderMinute,
      'eveningReminderEnabled': eveningReminderEnabled,
      'eveningReminderHour': eveningReminderHour,
      'eveningReminderMinute': eveningReminderMinute,
      'themePreference': themePreference.name,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json, {DateTime? now}) {
    final fallbackNow = now ?? DateTime.now();
    final fallbackDate =
        DateTime(fallbackNow.year, fallbackNow.month, fallbackNow.day);
    final parsedStart =
        DateTime.tryParse(json['journeyStartDate'] as String? ?? '');

    return AppSettings(
      nickname: json['nickname'] as String?,
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
      journeyStartDate: parsedStart != null
          ? DateTime(parsedStart.year, parsedStart.month, parsedStart.day)
          : fallbackDate,
      morningReminderEnabled: json['morningReminderEnabled'] as bool? ?? true,
      morningReminderHour:
          ((json['morningReminderHour'] as num?)?.toInt() ?? 7).clamp(0, 23),
      morningReminderMinute:
          ((json['morningReminderMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      eveningReminderEnabled: json['eveningReminderEnabled'] as bool? ?? true,
      eveningReminderHour:
          ((json['eveningReminderHour'] as num?)?.toInt() ?? 20).clamp(0, 23),
      eveningReminderMinute:
          ((json['eveningReminderMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      themePreference:
          AppThemePreference.fromName(json['themePreference'] as String?),
    );
  }
}
