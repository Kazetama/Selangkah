import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/habit_step.dart';
import '../models/journal_note.dart';

class DailySyncResult {
  final List<HabitStep> steps;
  final AppSettings settings;
  final bool didResetDay;

  const DailySyncResult({
    required this.steps,
    required this.settings,
    required this.didResetDay,
  });
}

/// Mengelola penyimpanan lokal JSON (SharedPreferences) serta logika reset harian,
/// perhitungan streak, dan countdown target wisuda.
class StorageService {
  static const String _stepsKey = 'selangkah_steps';
  static const String _notesKey = 'selangkah_notes';
  static const String _settingsKey = 'selangkah_settings';

  SharedPreferences? _prefs;

  StorageService([SharedPreferences? prefs]) : _prefs = prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<List<HabitStep>> loadSteps() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_stepsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => HabitStep.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSteps(List<HabitStep> steps) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(steps.map((s) => s.toJson()).toList());
    await prefs.setString(_stepsKey, encoded);
  }

  Future<List<JournalNote>> loadNotes() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_notesKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    final notes = decoded
        .map((item) => JournalNote.fromJson(item as Map<String, dynamic>))
        .toList();
    notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return notes;
  }

  Future<void> saveNotes(List<JournalNote> notes) async {
    final prefs = await _getPrefs();
    final sorted = [...notes]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final encoded = jsonEncode(sorted.map((n) => n.toJson()).toList());
    await prefs.setString(_notesKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return AppSettings.initial();

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AppSettings.fromJson(decoded);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  /// Mengecek pergantian hari. Jika sudah berganti hari:
  /// 1. Mereset status centang harian (`isCompletedToday = false`) di semua langkah.
  /// 2. Memutus streak ke 0 jika kemarin tidak ada langkah yang diselesaikan.
  Future<DailySyncResult> syncDailyReset({DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    final todayKey = formatDateKey(today);
    final yesterdayKey = formatDateKey(today.subtract(const Duration(days: 1)));

    var steps = await loadSteps();
    var settings = await loadSettings();

    if (settings.lastActiveDate == todayKey) {
      return DailySyncResult(
        steps: steps,
        settings: settings,
        didResetDay: false,
      );
    }

    final isFirstRun = settings.lastActiveDate == null;
    if (!isFirstRun) {
      steps = steps.map((s) => s.copyWith(isCompletedToday: false)).toList();
    }

    final keptStreakAlive = settings.lastCompletedDate == yesterdayKey ||
        settings.lastCompletedDate == todayKey;

    settings = settings.copyWith(
      currentStreak: keptStreakAlive ? settings.currentStreak : 0,
      lastActiveDate: todayKey,
      clearPreviousCompletedDate: true,
    );

    await saveSteps(steps);
    await saveSettings(settings);

    return DailySyncResult(
      steps: steps,
      settings: settings,
      didResetDay: !isFirstRun,
    );
  }

  /// Memperbarui streak secara akurat setiap kali pengguna mencentang atau
  /// membatalkan centang langkah pada hari ini.
  AppSettings evaluateStreakAfterToggle({
    required List<HabitStep> steps,
    required AppSettings settings,
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final todayKey = formatDateKey(today);
    final yesterdayKey = formatDateKey(today.subtract(const Duration(days: 1)));

    final completedTodayCount =
        steps.where((s) => s.isCompletedToday).length;

    if (completedTodayCount > 0) {
      if (settings.lastCompletedDate == todayKey) {
        return settings;
      }

      final nextStreak = settings.lastCompletedDate == yesterdayKey
          ? settings.currentStreak + 1
          : 1;
      final nextBest = max(settings.bestStreak, nextStreak);

      return settings.copyWith(
        currentStreak: nextStreak,
        bestStreak: nextBest,
        previousCompletedDate: settings.lastCompletedDate,
        clearPreviousCompletedDate: settings.lastCompletedDate == null,
        lastCompletedDate: todayKey,
        lastActiveDate: todayKey,
      );
    } else {
      if (settings.lastCompletedDate != todayKey) {
        return settings;
      }

      final revertedStreak =
          settings.currentStreak > 0 ? settings.currentStreak - 1 : 0;
      return settings.copyWith(
        currentStreak: revertedStreak,
        lastCompletedDate: settings.previousCompletedDate,
        clearLastCompletedDate: settings.previousCompletedDate == null,
        clearPreviousCompletedDate: true,
        lastActiveDate: todayKey,
      );
    }
  }

  /// Menghitung sisa hari menuju target wisuda berdasarkan tanggal kalender lokal.
  int daysUntilGraduation(AppSettings settings, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final target = dateOnly(settings.graduationTarget);
    final diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Menghasilkan base notificationId yang aman untuk alarm mingguan
  /// (masing-masing langkah memakai rentang 10 ID: baseId + 0..7).
  int generateNextNotificationId(List<HabitStep> existingSteps) {
    if (existingSteps.isEmpty) return 1000;
    final maxId = existingSteps.map((s) => s.notificationId).reduce(max);
    return maxId + 10;
  }
}
