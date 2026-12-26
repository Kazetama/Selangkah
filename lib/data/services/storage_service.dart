import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/daily_log.dart';
import '../models/habit_step.dart';
import '../models/journey_summary.dart';
import '../models/wishlist_item.dart';

/// Bundel data lengkap aplikasi Selangkah yang dimuat saat inisialisasi.
class SelangkahDataBundle {
  final AppSettings settings;
  final List<WishlistItem> wishlists;
  final List<HabitStep> steps;
  final Map<String, DailyLog> dailyLogs;

  const SelangkahDataBundle({
    required this.settings,
    required this.wishlists,
    required this.steps,
    required this.dailyLogs,
  });
}

/// Mengelola penyimpanan lokal offline (SharedPreferences JSON),
/// perlindungan data korup, serta migrasi otomatis dari skema v1 ke v2.
class StorageService {
  // Key v2 (arsitektur Selangkah: Wishlist + Habit + DailyLog permanen)
  static const String _v2SettingsKey = 'selangkah_v2_settings';
  static const String _v2WishlistsKey = 'selangkah_v2_wishlists';
  static const String _v2StepsKey = 'selangkah_v2_steps';
  static const String _v2DailyLogsKey = 'selangkah_v2_daily_logs';

  // Key v1 (untuk migrasi otomatis agar data pengguna lama tidak hilang)
  static const String _v1SettingsKey = 'selangkah_settings';
  static const String _v1StepsKey = 'selangkah_steps';
  static const String _v1NotesKey = 'selangkah_notes';

  SharedPreferences? _prefs;

  StorageService([SharedPreferences? prefs]) : _prefs = prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Memuat seluruh data v2; jika belum ada namun data v1 ditemukan,
  /// otomatis melakukan migrasi non-destruktif ke v2.
  Future<SelangkahDataBundle> loadAll({DateTime? now}) async {
    final prefs = await _getPrefs();
    final hasV2 = prefs.containsKey(_v2SettingsKey) ||
        prefs.containsKey(_v2WishlistsKey) ||
        prefs.containsKey(_v2StepsKey) ||
        prefs.containsKey(_v2DailyLogsKey);

    if (!hasV2 && _hasLegacyV1Data(prefs)) {
      return _migrateFromV1(prefs, now: now);
    }

    final settings = await loadSettings(now: now);
    final wishlists = await loadWishlists();
    final steps = await loadSteps();
    final dailyLogs = await loadDailyLogs();

    return SelangkahDataBundle(
      settings: settings,
      wishlists: wishlists,
      steps: steps,
      dailyLogs: dailyLogs,
    );
  }

  bool _hasLegacyV1Data(SharedPreferences prefs) {
    return prefs.containsKey(_v1SettingsKey) ||
        prefs.containsKey(_v1StepsKey) ||
        prefs.containsKey(_v1NotesKey);
  }

  Future<SelangkahDataBundle> _migrateFromV1(
    SharedPreferences prefs, {
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final todayKey = JourneySummary.formatDateKey(today);

    var settings = AppSettings.initial(now: current);
    final wishlists = <WishlistItem>[];
    final steps = <HabitStep>[];
    final logs = <String, DailyLog>{};

    // 1. Migrasi pengaturan & target wisuda lama -> WishlistItem
    final rawOldSettings = prefs.getString(_v1SettingsKey);
    if (rawOldSettings != null && rawOldSettings.isNotEmpty) {
      try {
        final json = jsonDecode(rawOldSettings) as Map<String, dynamic>;
        final nickname = json['nickname'] as String?;
        final onboarded = json['hasCompletedOnboarding'] as bool? ?? false;
        final rawGrad = json['graduationTarget'] as String?;
        final gradDate = rawGrad != null ? DateTime.tryParse(rawGrad) : null;

        settings = settings.copyWith(
          nickname: nickname,
          hasCompletedOnboarding: onboarded,
          journeyStartDate: today,
        );

        if (onboarded && gradDate != null) {
          wishlists.add(
            WishlistItem(
              id: 'migrated_graduation',
              title: 'Target Wisuda',
              description: 'Target yang dimigrasikan dari Selangkah versi awal.',
              category: HabitCategory.learning,
              targetDate: gradDate,
              createdAt: today,
            ),
          );
        }
      } catch (_) {
        // Abaikan jika data lama rusak.
      }
    }

    // 2. Migrasi daftar habit lama + status selesai hari ini
    final rawOldSteps = prefs.getString(_v1StepsKey);
    final completedTodayIds = <String>[];
    final completedTodaySnapshots = <String, String>{};
    if (rawOldSteps != null && rawOldSteps.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOldSteps) as List<dynamic>;
        for (final item in decoded.whereType<Map<String, dynamic>>()) {
          final id = item['id']?.toString() ?? '';
          final title = (item['title'] as String? ?? '').trim();
          if (id.isEmpty || title.isEmpty) continue;

          final rawDays = (item['activeDays'] as List<dynamic>?)
                  ?.map((e) => (e as num).toInt())
                  .where((d) => d >= 1 && d <= 7)
                  .toSet()
                  .toList() ??
              List<int>.from(HabitStep.allDays);
          rawDays.sort();

          final step = HabitStep(
            id: id,
            title: title,
            category: HabitCategory.fromName(item['category'] as String?),
            activeDays: rawDays.isEmpty ? List<int>.from(HabitStep.allDays) : rawDays,
            createdAt: today,
          );
          steps.add(step);

          if (item['isCompletedToday'] == true) {
            completedTodayIds.add(step.id);
            completedTodaySnapshots[step.id] = step.title;
          }
        }
      } catch (_) {
        // Abaikan jika JSON habit lama rusak.
      }
    }

    if (completedTodayIds.isNotEmpty) {
      logs[todayKey] = DailyLog(
        dateKey: todayKey,
        completedHabitIds: completedTodayIds,
        completedHabitSnapshots: completedTodaySnapshots,
        updatedAt: current,
      );
    }

    // 3. Migrasi catatan jurnal lama -> DailyLog per tanggal
    DateTime earliestDate = today;
    final rawOldNotes = prefs.getString(_v1NotesKey);
    if (rawOldNotes != null && rawOldNotes.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOldNotes) as List<dynamic>;
        for (final item in decoded.whereType<Map<String, dynamic>>()) {
          final content = (item['content'] as String? ?? '').trim();
          if (content.isEmpty) continue;
          final createdAt =
              DateTime.tryParse(item['createdAt'] as String? ?? '') ?? current;
          final dateOnly =
              DateTime(createdAt.year, createdAt.month, createdAt.day);
          if (dateOnly.isBefore(earliestDate)) {
            earliestDate = dateOnly;
          }

          final key = JourneySummary.formatDateKey(dateOnly);
          final existing = logs[key] ?? DailyLog.empty(key, now: createdAt);
          final nextReflection = existing.reflection.isEmpty
              ? content
              : '${existing.reflection}\n\n$content';
          logs[key] = existing.copyWith(
            reflection: nextReflection,
            updatedAt: createdAt,
          );
        }
      } catch (_) {
        // Abaikan jika JSON catatan lama rusak.
      }
    }

    settings = settings.copyWith(journeyStartDate: earliestDate);

    await saveSettings(settings);
    await saveWishlists(wishlists);
    await saveSteps(steps);
    await saveDailyLogs(logs);

    return SelangkahDataBundle(
      settings: settings,
      wishlists: wishlists,
      steps: steps,
      dailyLogs: logs,
    );
  }

  Future<AppSettings> loadSettings({DateTime? now}) async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_v2SettingsKey);
    if (raw == null || raw.isEmpty) return AppSettings.initial(now: now);

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded, now: now);
    } catch (_) {
      return AppSettings.initial(now: now);
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_v2SettingsKey, jsonEncode(settings.toJson()));
  }

  Future<List<WishlistItem>> loadWishlists() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_v2WishlistsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(WishlistItem.fromJson)
          .where((item) => item.id.isNotEmpty && item.title.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWishlists(List<WishlistItem> wishlists) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(wishlists.map((w) => w.toJson()).toList());
    await prefs.setString(_v2WishlistsKey, encoded);
  }

  Future<List<HabitStep>> loadSteps() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_v2StepsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(HabitStep.fromJson)
          .where((step) => step.id.isNotEmpty && step.title.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSteps(List<HabitStep> steps) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(steps.map((s) => s.toJson()).toList());
    await prefs.setString(_v2StepsKey, encoded);
  }

  Future<Map<String, DailyLog>> loadDailyLogs() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_v2DailyLogsKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, DailyLog>{};
      for (final entry in decoded.entries) {
        if (entry.value is! Map<String, dynamic>) continue;
        final log = DailyLog.fromJson(entry.value as Map<String, dynamic>);
        if (log.dateKey.isNotEmpty) {
          result[log.dateKey] = log;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveDailyLogs(Map<String, DailyLog> logs) async {
    final prefs = await _getPrefs();
    final mapped = logs.map((key, value) => MapEntry(key, value.toJson()));
    await prefs.setString(_v2DailyLogsKey, jsonEncode(mapped));
  }
}
