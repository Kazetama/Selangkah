import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:selangkah/data/app_controller.dart';
import 'package:selangkah/data/models/app_settings.dart';
import 'package:selangkah/data/models/daily_log.dart';
import 'package:selangkah/data/models/habit_step.dart';
import 'package:selangkah/data/models/wishlist_item.dart';
import 'package:selangkah/data/services/notification_service.dart';
import 'package:selangkah/data/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotificationService extends NotificationService {
  int syncCount = 0;
  int testCount = 0;
  AppSettings? lastSyncedSettings;
  Completer<void>? initGate;

  @override
  Future<void> init() async {
    if (initGate != null) {
      await initGate!.future;
    }
  }

  @override
  Future<NotificationSyncResult> syncDailyReminders(
    AppSettings settings,
  ) async {
    syncCount += 1;
    lastSyncedSettings = settings;
    return const NotificationSyncResult(succeeded: true);
  }

  @override
  Future<bool> showTestNotification({String? nickname}) async {
    testCount += 1;
    return true;
  }
}

class _CountingStorageService extends StorageService {
  int dailyLogSaveCount = 0;

  _CountingStorageService(super.prefs);

  @override
  Future<void> saveDailyLogs(Map<String, DailyLog> logs) async {
    dailyLogSaveCount += 1;
    await super.saveDailyLogs(logs);
  }
}

void main() {
  late _CountingStorageService storage;
  late _FakeNotificationService notifications;
  late DateTime fakeNow;
  late AppController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = _CountingStorageService(prefs);
    notifications = _FakeNotificationService();
    // Sabtu, 26 Desember 2026 (weekday == 6)
    fakeNow = DateTime(2026, 12, 26, 9, 0);
    controller = AppController(
      storage: storage,
      notifications: notifications,
      nowProvider: () => fakeNow,
      logSaveDebounce: Duration.zero,
    );
    await controller.init();
    await controller.backgroundNotificationInit;
  });

  tearDown(() {
    controller.dispose();
  });

  test('onboarding membuat wishlist & habit pertama serta sinkron notif Pagi/Malam', () async {
    await controller.completeOnboarding(
      nickname: 'Raka',
      firstWishlistTitle: 'Mulai rutin gym tahun depan',
      firstWishlistCategory: HabitCategory.fitness,
      firstHabitTitle: 'Latihan 30 menit',
      morningEnabled: true,
      morningHour: 7,
      morningMinute: 0,
      eveningEnabled: true,
      eveningHour: 20,
      eveningMinute: 30,
    );

    expect(controller.settings.hasCompletedOnboarding, isTrue);
    expect(controller.settings.nickname, 'Raka');
    expect(controller.wishlists.length, 1);
    expect(controller.steps.length, 1);
    expect(controller.steps.first.wishlistId, controller.wishlists.first.id);
    expect(notifications.syncCount, 1);
    expect(notifications.lastSyncedSettings?.formattedEveningTime, '20:30');
  });

  test('filter habit berdasarkan hari aktif dan pertahankan snapshot saat habit dihapus', () async {
    await controller.completeOnboarding(
      nickname: 'Raka',
      morningEnabled: true,
      morningHour: 7,
      morningMinute: 0,
      eveningEnabled: true,
      eveningHour: 20,
      eveningMinute: 0,
    );

    await controller.saveStep(
      HabitStep(
        id: '',
        title: 'Lari Pagi Sabtu',
        category: HabitCategory.fitness,
        activeDays: [DateTime.saturday],
        createdAt: fakeNow,
      ),
    );
    await controller.saveStep(
      HabitStep(
        id: '',
        title: 'Push Day Senin',
        category: HabitCategory.fitness,
        activeDays: [DateTime.monday],
        createdAt: fakeNow,
      ),
    );

    expect(controller.todayScheduledSteps.length, 1);
    expect(controller.todayScheduledSteps.first.title, 'Lari Pagi Sabtu');
    expect(controller.otherDaySteps.length, 1);
    expect(controller.otherDaySteps.first.title, 'Push Day Senin');

    final saturdayStep = controller.todayScheduledSteps.first;
    await controller.toggleStepForDate(saturdayStep, true);
    expect(controller.summary.currentStreak, 1);

    await controller.deleteStep(saturdayStep);
    final day1Log = controller.journeyLogs().first;
    expect(day1Log.completedHabitSnapshots[saturdayStep.id], 'Lari Pagi Sabtu');
    expect(controller.summary.currentStreak, 1);
  });

  test('pergantian hari via refreshCurrentDate melestarikan Hari ke-1 dan masuk Hari ke-2', () async {
    await controller.completeOnboarding(
      nickname: 'Raka',
      firstWishlistTitle: 'Hidup Sehat',
      firstHabitTitle: 'Minum Air 2L',
      morningEnabled: true,
      morningHour: 7,
      morningMinute: 0,
      eveningEnabled: true,
      eveningHour: 20,
      eveningMinute: 0,
    );

    final habit = controller.steps.first;
    final wishlist = controller.wishlists.first;

    await controller.toggleStepForDate(habit, true);
    await controller.addActivity(
      title: 'Beli botol minum 1L',
      wishlistId: wishlist.id,
    );
    await controller.updateDailyCheckIn(
      reflection: 'Hari 1 berjalan lancar!',
      mood: DailyMood.good,
    );

    expect(controller.summary.currentDayNumber, 1);
    expect(controller.summary.currentStreak, 1);
    expect(controller.contributionCountForWishlist(wishlist.id), 2);

    fakeNow = DateTime(2026, 12, 27, 8, 0);
    controller.refreshCurrentDate();

    expect(controller.summary.currentDayNumber, 2);
    expect(controller.isStepCompletedToday(habit.id), isFalse);
    expect(controller.summary.currentStreak, 1);

    await controller.toggleStepForDate(habit, true);
    expect(controller.summary.currentStreak, 2);
    expect(controller.journeyLogs(ascending: true).length, 2);
    expect(controller.journeyLogs(ascending: true).first.dateKey, '2026-12-26');
    expect(controller.journeyLogs(ascending: true).last.dateKey, '2026-12-27');

    await controller.toggleStepForDate(habit, false);
    expect(controller.summary.currentStreak, 1);
    expect(controller.summary.bestStreak, 1);
  });

  test('tandai wishlist tercapai menambah XP dan membuka lencana Impian Tercapai', () async {
    await controller.saveWishlist(
      WishlistItem(
        id: '',
        title: 'Mulai Gym Rutin',
        category: HabitCategory.fitness,
        createdAt: fakeNow,
      ),
    );

    final item = controller.wishlists.first;
    expect(controller.summary.achievedWishlists, 0);

    await controller.toggleWishlistAchieved(item);
    expect(controller.summary.achievedWishlists, 1);
    expect(controller.summary.totalXp, 100);
    expect(
      controller.summary.badges
          .firstWhere((b) => b.id == 'wishlist_achieved')
          .unlocked,
      isTrue,
    );
  });

  group('Optimasi Performa AppController', () {
    test('summary & journeyLogs ter-cache (identik) sampai data benar-benar berubah', () async {
      final s1 = controller.summary;
      final s2 = controller.summary;
      final logs1 = controller.journeyLogs();
      final logs2 = controller.journeyLogs();

      expect(identical(s1, s2), isTrue);
      expect(identical(logs1, logs2), isTrue);

      await controller.addActivity(title: 'Jogging pagi');
      final s3 = controller.summary;
      expect(identical(s1, s3), isFalse);
      expect(s3.totalActivities, 1);
    });

    test('themeNotifier terisolasi dari perubahan habit & hanya terpicu saat tema berubah', () async {
      var themeEvents = 0;
      controller.themeNotifier.addListener(() => themeEvents += 1);

      await controller.addActivity(title: 'Latihan peregangan');
      expect(themeEvents, 0);

      await controller.updateThemePreference(AppThemePreference.dark);
      expect(themeEvents, 1);
      expect(controller.themeNotifier.value, AppThemePreference.dark);

      // Mengatur nilai yang sama tidak memicu rebuild berulang.
      await controller.updateThemePreference(AppThemePreference.dark);
      expect(themeEvents, 1);
    });

    test('startup non-blocking: loading selesai sebelum inisialisasi notifikasi rampung', () async {
      final prefs = await SharedPreferences.getInstance();
      final slowNotif = _FakeNotificationService()..initGate = Completer<void>();
      final fastController = AppController(
        storage: StorageService(prefs),
        notifications: slowNotif,
        nowProvider: () => fakeNow,
      );
      addTearDown(fastController.dispose);

      await fastController.init();
      // UI sudah siap meski inisialisasi notifikasi belum selesai.
      expect(fastController.loading, isFalse);

      slowNotif.initGate!.complete();
      await fastController.backgroundNotificationInit;
    });

    test('debounced save menggabungkan beberapa centang cepat menjadi satu kali tulis ke disk', () async {
      final prefs = await SharedPreferences.getInstance();
      final countingStorage = _CountingStorageService(prefs);
      final debouncedController = AppController(
        storage: countingStorage,
        notifications: notifications,
        nowProvider: () => fakeNow,
        logSaveDebounce: const Duration(milliseconds: 200),
      );
      addTearDown(debouncedController.dispose);
      await debouncedController.init();

      await debouncedController.saveStep(
        HabitStep(id: 'h1', title: 'Habit 1', createdAt: fakeNow),
      );
      await debouncedController.saveStep(
        HabitStep(id: 'h2', title: 'Habit 2', createdAt: fakeNow),
      );
      await debouncedController.saveStep(
        HabitStep(id: 'h3', title: 'Habit 3', createdAt: fakeNow),
      );

      // 3 aksi beruntun dalam satu waktu -> belum menulis 3x ke disk
      await debouncedController.toggleStepForDate(
        debouncedController.steps[0],
        true,
      );
      await debouncedController.toggleStepForDate(
        debouncedController.steps[1],
        true,
      );
      await debouncedController.toggleStepForDate(
        debouncedController.steps[2],
        true,
      );
      expect(countingStorage.dailyLogSaveCount, 0);

      // Flush -> hanya 1 kali tulis JSON untuk ketiga perubahan sekaligus
      await debouncedController.flushPendingSaves();
      expect(countingStorage.dailyLogSaveCount, 1);

      final persisted = await countingStorage.loadDailyLogs();
      expect(persisted['2026-12-26']?.completedHabitIds.length, 3);
    });
  });
}
