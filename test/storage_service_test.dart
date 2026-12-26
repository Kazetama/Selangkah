import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:selangkah/data/models/app_settings.dart';
import 'package:selangkah/data/models/daily_log.dart';
import 'package:selangkah/data/models/habit_step.dart';
import 'package:selangkah/data/models/journey_summary.dart';
import 'package:selangkah/data/models/wishlist_item.dart';
import 'package:selangkah/data/services/notification_service.dart';
import 'package:selangkah/data/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = StorageService(prefs);
  });

  group('StorageService v2 & Migrasi', () {
    test('simpan dan muat wishlist, habit, daily log, dan pengaturan', () async {
      final now = DateTime(2026, 12, 26, 8, 30);
      final wishlist = WishlistItem(
        id: 'w1',
        title: 'Mulai rutin gym tahun depan',
        description: 'Biar lebih bugar dan berenergi',
        category: HabitCategory.fitness,
        targetDate: DateTime(2027, 6, 1),
        createdAt: now,
      );
      final step = HabitStep(
        id: 'h1',
        title: 'Latihan Gym 30 Menit',
        category: HabitCategory.fitness,
        activeDays: [DateTime.monday, DateTime.wednesday, DateTime.friday],
        wishlistId: 'w1',
        createdAt: now,
      );
      final log = DailyLog(
        dateKey: '2026-12-26',
        completedHabitIds: ['h1'],
        completedHabitSnapshots: {'h1': 'Latihan Gym 30 Menit'},
        activities: [
          DailyActivity(
            id: 'a1',
            title: 'Daftar member gym pertama kali',
            createdAt: now,
            wishlistId: 'w1',
          ),
        ],
        reflection: 'Hari pertama semangat!',
        mood: DailyMood.great,
        updatedAt: now,
      );
      final settings = AppSettings(
        nickname: 'Andi',
        hasCompletedOnboarding: true,
        journeyStartDate: DateTime(2026, 12, 26),
        morningReminderHour: 6,
        morningReminderMinute: 30,
        eveningReminderHour: 21,
        eveningReminderMinute: 0,
        themePreference: AppThemePreference.dark,
      );

      await storage.saveWishlists([wishlist]);
      await storage.saveSteps([step]);
      await storage.saveDailyLogs({'2026-12-26': log});
      await storage.saveSettings(settings);

      final loaded = await storage.loadAll(now: now);
      expect(loaded.settings.nickname, 'Andi');
      expect(loaded.settings.formattedMorningTime, '06:30');
      expect(loaded.settings.formattedEveningTime, '21:00');
      expect(loaded.settings.themePreference, AppThemePreference.dark);
      expect(loaded.wishlists.length, 1);
      expect(loaded.wishlists.first.title, 'Mulai rutin gym tahun depan');
      expect(loaded.steps.length, 1);
      expect(loaded.steps.first.scheduleLabel, 'Sen, Rab, Jum');
      expect(loaded.dailyLogs['2026-12-26']?.activities.length, 1);
      expect(loaded.dailyLogs['2026-12-26']?.mood, DailyMood.great);
    });

    test('migrasi otomatis dari data v1 ke v2 tanpa kehilangan riwayat', () async {
      SharedPreferences.setMockInitialValues({
        'selangkah_settings': jsonEncode({
          'nickname': 'Budi',
          'hasCompletedOnboarding': true,
          'graduationTarget': '2027-04-01T00:00:00.000',
        }),
        'selangkah_steps': jsonEncode([
          {
            'id': 'old_1',
            'notificationId': 1000,
            'title': 'Push Day Gym',
            'category': 'gym',
            'activeDays': [1, 3, 5],
            'isCompletedToday': true,
          },
        ]),
        'selangkah_notes': jsonEncode([
          {
            'id': 'n1',
            'createdAt': '2026-12-20T21:00:00.000',
            'content': 'Mulai mencatat perubahan.',
          },
        ]),
      });

      final prefs = await SharedPreferences.getInstance();
      final migratedStorage = StorageService(prefs);
      final bundle = await migratedStorage.loadAll(
        now: DateTime(2026, 12, 26, 10, 0),
      );

      expect(bundle.settings.nickname, 'Budi');
      expect(bundle.settings.hasCompletedOnboarding, isTrue);
      expect(bundle.settings.journeyStartDate, DateTime(2026, 12, 20));
      expect(bundle.wishlists.length, 1);
      expect(bundle.wishlists.first.title, 'Target Wisuda');
      expect(bundle.steps.length, 1);
      expect(bundle.steps.first.category, HabitCategory.fitness);
      expect(bundle.dailyLogs['2026-12-26']?.completedHabitIds, ['old_1']);
      expect(
        bundle.dailyLogs['2026-12-20']?.reflection,
        'Mulai mencatat perubahan.',
      );
    });

    test('tahan terhadap JSON korup tanpa crash', () async {
      SharedPreferences.setMockInitialValues({
        'selangkah_v2_settings': '{rusak',
        'selangkah_v2_wishlists': 'bukan-json',
        'selangkah_v2_steps': '12345',
        'selangkah_v2_daily_logs': '[]',
      });
      final prefs = await SharedPreferences.getInstance();
      final corruptStorage = StorageService(prefs);

      final bundle = await corruptStorage.loadAll(
        now: DateTime(2026, 12, 26),
      );
      expect(bundle.settings.hasCompletedOnboarding, isFalse);
      expect(bundle.wishlists, isEmpty);
      expect(bundle.steps, isEmpty);
      expect(bundle.dailyLogs, isEmpty);
    });
  });

  group('JourneySummary & Gamifikasi Ringan', () {
    test('hitung Hari ke-N, streak, bestStreak, XP, level, dan milestone akurat', () {
      final start = DateTime(2026, 12, 1);
      final settings = AppSettings(
        nickname: 'Andi',
        hasCompletedOnboarding: true,
        journeyStartDate: start,
      );

      final logs = <String, DailyLog>{
        '2026-12-01': DailyLog(
          dateKey: '2026-12-01',
          completedHabitIds: ['h1'],
          completedHabitSnapshots: {'h1': 'Gym'},
          reflection: 'Hari 1 dimulai',
          updatedAt: DateTime(2026, 12, 1, 20),
        ),
        '2026-12-02': DailyLog(
          dateKey: '2026-12-02',
          completedHabitIds: ['h1'],
          completedHabitSnapshots: {'h1': 'Gym'},
          updatedAt: DateTime(2026, 12, 2, 20),
        ),
        '2026-12-03': DailyLog(
          dateKey: '2026-12-03',
          activities: [
            DailyActivity(
              id: 'a1',
              title: 'Lari pagi 3 km',
              createdAt: DateTime(2026, 12, 3, 7),
            ),
          ],
          updatedAt: DateTime(2026, 12, 3, 7),
        ),
      };

      final wishlists = [
        WishlistItem(
          id: 'w1',
          title: 'Mulai Gym',
          createdAt: start,
          isAchieved: true,
          achievedAt: DateTime(2026, 12, 3),
        ),
      ];

      // Di hari ke-3: streak 3, best 3, milestone Langkah Pertama + Mulai Ritme + Impian Tercapai terbuka
      final summaryDay3 = JourneySummary.compute(
        settings: settings,
        logs: logs,
        wishlists: wishlists,
        now: DateTime(2026, 12, 3, 21),
      );
      expect(summaryDay3.currentDayNumber, 3);
      expect(summaryDay3.currentStreak, 3);
      expect(summaryDay3.bestStreak, 3);
      expect(summaryDay3.totalActiveDays, 3);
      expect(summaryDay3.totalXp, 145); // 2*10 + 1*10 + 1*15 + 100
      expect(summaryDay3.level, 2);
      expect(
        summaryDay3.badges.firstWhere((b) => b.id == 'first_step').unlocked,
        isTrue,
      );
      expect(
        summaryDay3.badges.firstWhere((b) => b.id == 'three_days').unlocked,
        isTrue,
      );
      expect(
        summaryDay3.badges
            .firstWhere((b) => b.id == 'wishlist_achieved')
            .unlocked,
        isTrue,
      );

      // Bolos hari ke-4 -> di hari ke-5, currentStreak jadi 0, bestStreak tetap 3
      final summaryDay5 = JourneySummary.compute(
        settings: settings,
        logs: logs,
        wishlists: wishlists,
        now: DateTime(2026, 12, 5, 9),
      );
      expect(summaryDay5.currentDayNumber, 5);
      expect(summaryDay5.currentStreak, 0);
      expect(summaryDay5.bestStreak, 3);
    });
  });

  group('NotificationService penjadwalan', () {
    test('init mendeteksi zona waktu yang cocok dengan offset perangkat', () async {
      final service = NotificationService();
      await service.init();
      expect(tz.local.currentTimeZone.offset, DateTime.now().timeZoneOffset);
    });

    test('computeNextInstance memilih hari ini jika belum lewat dan besok jika sudah lewat', () {
      tz_data.initializeTimeZones();
      final loc = tz.getLocation('Asia/Jakarta');
      final service = NotificationService();
      final reference = tz.TZDateTime(loc, 2026, 12, 26, 10, 0);

      final evening = service.computeNextInstance(
        20,
        0,
        referenceNow: reference,
      );
      expect(evening.day, 26);
      expect(evening.hour, 20);

      final morning = service.computeNextInstance(
        7,
        0,
        referenceNow: reference,
      );
      expect(morning.day, 27);
      expect(morning.hour, 7);
    });
  });
}
