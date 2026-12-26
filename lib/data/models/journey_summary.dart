import 'dart:math';

import 'app_settings.dart';
import 'daily_log.dart';
import 'wishlist_item.dart';

/// Lencana pencapaian ringan dalam perjalanan perubahan.
class MilestoneBadge {
  final String id;
  final String title;
  final String subtitle;
  final bool unlocked;
  final int currentValue;
  final int targetValue;

  const MilestoneBadge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.unlocked,
    required this.currentValue,
    required this.targetValue,
  });

  double get progress =>
      targetValue <= 0 ? 1.0 : (currentValue / targetValue).clamp(0.0, 1.0);
}

/// Ringkasan statistik perjalanan, streak, level XP, dan lencana milestone.
/// Seluruh angka dihitung deterministik dari riwayat [DailyLog] & [WishlistItem]
/// sehingga selalu akurat saat undo, edit, atau ganti hari.
class JourneySummary {
  static const int xpPerHabit = 10;
  static const int xpPerActivity = 10;
  static const int xpPerReflection = 15;
  static const int xpPerAchievedWishlist = 100;
  static const int xpPerLevel = 120;

  final int currentDayNumber;
  final int currentStreak;
  final int bestStreak;
  final int totalActiveDays;
  final int totalCompletedHabits;
  final int totalActivities;
  final int totalReflections;
  final int achievedWishlists;
  final int totalXp;
  final int level;
  final String levelTitle;
  final int xpInCurrentLevel;
  final int xpForNextLevel;
  final List<MilestoneBadge> badges;

  const JourneySummary({
    required this.currentDayNumber,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalActiveDays,
    required this.totalCompletedHabits,
    required this.totalActivities,
    required this.totalReflections,
    required this.achievedWishlists,
    required this.totalXp,
    required this.level,
    required this.levelTitle,
    required this.xpInCurrentLevel,
    required this.xpForNextLevel,
    required this.badges,
  });

  double get levelProgress => xpForNextLevel <= 0
      ? 1.0
      : (xpInCurrentLevel / xpForNextLevel).clamp(0.0, 1.0);

  int get unlockedBadgeCount => badges.where((b) => b.unlocked).length;

  /// Menghitung nomor hari perjalanan ("Hari ke-1", "Hari ke-2", ...) untuk
  /// sebuah tanggal terhadap [journeyStartDate].
  static int dayNumberForDate({
    required DateTime journeyStartDate,
    required DateTime date,
  }) {
    final start = DateTime(
      journeyStartDate.year,
      journeyStartDate.month,
      journeyStartDate.day,
    );
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(start).inDays;
    return diff < 0 ? 1 : diff + 1;
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Menghitung ringkasan lengkap dari riwayat harian & wishlist.
  factory JourneySummary.compute({
    required AppSettings settings,
    required Map<String, DailyLog> logs,
    required List<WishlistItem> wishlists,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final todayKey = formatDateKey(today);
    final yesterdayKey = formatDateKey(today.subtract(const Duration(days: 1)));

    final activeDates = <DateTime>[];
    final activeDateKeys = <String>{};
    var totalHabits = 0;
    var totalActivities = 0;
    var totalReflections = 0;

    for (final log in logs.values) {
      if (!log.hasProgress) continue;
      final parsed = parseDateKey(log.dateKey);
      if (parsed == null) continue;
      activeDates.add(parsed);
      activeDateKeys.add(log.dateKey);
      totalHabits += log.completedHabitIds.length;
      totalActivities += log.activities.length;
      if (log.reflection.trim().isNotEmpty) {
        totalReflections += 1;
      }
    }

    activeDates.sort();

    // Hitung bestStreak dari seluruh rangkaian hari berurutan.
    var bestStreak = 0;
    var running = 0;
    DateTime? previous;
    for (final date in activeDates) {
      if (previous != null && date.difference(previous).inDays == 1) {
        running += 1;
      } else {
        running = 1;
      }
      bestStreak = max(bestStreak, running);
      previous = date;
    }

    // Hitung currentStreak: hidup jika hari ini atau kemarin ada progres.
    var currentStreak = 0;
    DateTime? cursor;
    if (activeDateKeys.contains(todayKey)) {
      cursor = today;
    } else if (activeDateKeys.contains(yesterdayKey)) {
      cursor = today.subtract(const Duration(days: 1));
    }

    while (cursor != null && activeDateKeys.contains(formatDateKey(cursor))) {
      currentStreak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final achievedWishlists = wishlists.where((w) => w.isAchieved).length;
    final totalXp = (totalHabits * xpPerHabit) +
        (totalActivities * xpPerActivity) +
        (totalReflections * xpPerReflection) +
        (achievedWishlists * xpPerAchievedWishlist);

    final level = (totalXp ~/ xpPerLevel) + 1;
    final xpInLevel = totalXp % xpPerLevel;
    final totalActiveDays = activeDateKeys.length;
    final currentDay = dayNumberForDate(
      journeyStartDate: settings.journeyStartDate,
      date: today,
    );

    final badges = <MilestoneBadge>[
      MilestoneBadge(
        id: 'first_step',
        title: 'Langkah Pertama',
        subtitle: 'Mulai mencatat progres di Hari pertama aktif',
        unlocked: totalActiveDays >= 1,
        currentValue: totalActiveDays,
        targetValue: 1,
      ),
      MilestoneBadge(
        id: 'three_days',
        title: 'Mulai Ritme',
        subtitle: 'Capai 3 hari berturut-turut',
        unlocked: bestStreak >= 3,
        currentValue: bestStreak,
        targetValue: 3,
      ),
      MilestoneBadge(
        id: 'seven_days',
        title: 'Pejuang 7 Hari',
        subtitle: 'Capai streak 7 hari konsisten',
        unlocked: bestStreak >= 7,
        currentValue: bestStreak,
        targetValue: 7,
      ),
      MilestoneBadge(
        id: 'fourteen_days',
        title: 'Dua Minggu Tangguh',
        subtitle: 'Aktif mencatat selama 14 hari',
        unlocked: totalActiveDays >= 14,
        currentValue: totalActiveDays,
        targetValue: 14,
      ),
      MilestoneBadge(
        id: 'thirty_days',
        title: 'Sebulan Berubah',
        subtitle: 'Aktif membangun kebiasaan 30 hari',
        unlocked: totalActiveDays >= 30,
        currentValue: totalActiveDays,
        targetValue: 30,
      ),
      MilestoneBadge(
        id: 'wishlist_achieved',
        title: 'Impian Tercapai',
        subtitle: 'Wujudkan minimal 1 wishlist impianmu',
        unlocked: achievedWishlists >= 1,
        currentValue: achievedWishlists,
        targetValue: 1,
      ),
      MilestoneBadge(
        id: 'reflective',
        title: 'Penjaga Refleksi',
        subtitle: 'Isi 7 kali check-in progres harian',
        unlocked: totalReflections >= 7,
        currentValue: totalReflections,
        targetValue: 7,
      ),
    ];

    return JourneySummary(
      currentDayNumber: currentDay,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalActiveDays: totalActiveDays,
      totalCompletedHabits: totalHabits,
      totalActivities: totalActivities,
      totalReflections: totalReflections,
      achievedWishlists: achievedWishlists,
      totalXp: totalXp,
      level: level,
      levelTitle: _levelTitleFor(level),
      xpInCurrentLevel: xpInLevel,
      xpForNextLevel: xpPerLevel,
      badges: badges,
    );
  }

  static String _levelTitleFor(int level) {
    if (level <= 1) return 'Pemula';
    if (level == 2) return 'Pelangkah Awal';
    if (level == 3) return 'Pembangun Ritme';
    if (level == 4) return 'Konsisten';
    if (level == 5) return 'Tangguh';
    if (level <= 7) return 'Pengubah Hidup';
    return 'Inspirator Perubahan';
  }
}
