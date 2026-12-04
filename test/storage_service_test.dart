import 'package:flutter_test/flutter_test.dart';
import 'package:selangkah/data/models/app_settings.dart';
import 'package:selangkah/data/models/habit_step.dart';
import 'package:selangkah/data/models/journal_note.dart';
import 'package:selangkah/data/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = StorageService(prefs);
  });

  group('StorageService & Habit Logic', () {
    test('simpan dan muat langkah habit dengan JSON', () async {
      final step = HabitStep(
        id: 'step-1',
        notificationId: 1000,
        title: 'Latihan Gym — Push Day',
        category: HabitCategory.gym,
        hour: 17,
        minute: 0,
        activeDays: [DateTime.monday, DateTime.wednesday, DateTime.friday],
      );

      await storage.saveSteps([step]);
      final loaded = await storage.loadSteps();

      expect(loaded.length, 1);
      expect(loaded.first.title, 'Latihan Gym — Push Day');
      expect(loaded.first.category, HabitCategory.gym);
      expect(loaded.first.formattedTime, '17:00');
      expect(loaded.first.scheduleLabel, 'Sen, Rab, Jum');
    });

    test('simpan dan urutkan catatan dari yang paling baru', () async {
      final older = JournalNote(
        id: 'n1',
        createdAt: DateTime(2026, 12, 1, 21, 0),
        content: 'Hari pertama mulai konsisten',
      );
      final newer = JournalNote(
        id: 'n2',
        createdAt: DateTime(2026, 12, 2, 22, 0),
        content: 'Berhasil tidur sebelum 22:30',
      );

      await storage.saveNotes([older, newer]);
      final loaded = await storage.loadNotes();

      expect(loaded.length, 2);
      expect(loaded.first.id, 'n2');
      expect(loaded.last.id, 'n1');
    });

    test('streak bertambah, bertahan lintas hari, batal saat uncheck, dan putus jika bolos', () async {
      final day1 = DateTime(2026, 12, 1, 9, 0);
      final day2 = DateTime(2026, 12, 2, 8, 0);
      final day4 = DateTime(2026, 12, 4, 8, 0);

      await storage.saveSteps([
        const HabitStep(
          id: 's1',
          notificationId: 1000,
          title: 'Minum Air Pagi',
          category: HabitCategory.meal,
          hour: 7,
          minute: 0,
        ),
        const HabitStep(
          id: 's2',
          notificationId: 1010,
          title: 'Tidur Maksimal 22:30',
          category: HabitCategory.sleep,
          hour: 22,
          minute: 30,
        ),
      ]);

      // Hari 1: inisialisasi & centang 1 langkah -> streak jadi 1
      var sync1 = await storage.syncDailyReset(now: day1);
      expect(sync1.settings.currentStreak, 0);

      var steps = [
        sync1.steps[0].copyWith(isCompletedToday: true),
        sync1.steps[1],
      ];
      var settings = storage.evaluateStreakAfterToggle(
        steps: steps,
        settings: sync1.settings,
        now: day1,
      );
      expect(settings.currentStreak, 1);

      // Batal centang di hari yang sama -> streak kembali ke 0
      steps = [
        steps[0].copyWith(isCompletedToday: false),
        steps[1],
      ];
      settings = storage.evaluateStreakAfterToggle(
        steps: steps,
        settings: settings,
        now: day1,
      );
      expect(settings.currentStreak, 0);

      // Centang lagi di Hari 1 -> streak jadi 1, simpan ke storage
      steps = [
        steps[0].copyWith(isCompletedToday: true),
        steps[1],
      ];
      settings = storage.evaluateStreakAfterToggle(
        steps: steps,
        settings: settings,
        now: day1,
      );
      expect(settings.currentStreak, 1);
      await storage.saveSteps(steps);
      await storage.saveSettings(settings);

      // Hari 2: reset harian mereset centang, tapi streak masih 1 karena kemarin aktif
      final sync2 = await storage.syncDailyReset(now: day2);
      expect(sync2.didResetDay, isTrue);
      expect(sync2.steps.every((s) => !s.isCompletedToday), isTrue);
      expect(sync2.settings.currentStreak, 1);

      // Centang di Hari 2 -> streak naik ke 2
      final stepsDay2 = [
        sync2.steps[0].copyWith(isCompletedToday: true),
        sync2.steps[1],
      ];
      final settingsDay2 = storage.evaluateStreakAfterToggle(
        steps: stepsDay2,
        settings: sync2.settings,
        now: day2,
      );
      expect(settingsDay2.currentStreak, 2);
      expect(settingsDay2.bestStreak, 2);
      await storage.saveSteps(stepsDay2);
      await storage.saveSettings(settingsDay2);

      // Hari 4 (bolos Hari 3): reset harian memutus streak jadi 0
      final sync4 = await storage.syncDailyReset(now: day4);
      expect(sync4.didResetDay, isTrue);
      expect(sync4.settings.currentStreak, 0);
      expect(sync4.settings.bestStreak, 2);
    });

    test('hitung mundur target wisuda akurat per tanggal kalender', () {
      final settings = AppSettings(graduationTarget: DateTime(2027, 4, 1));
      final today = DateTime(2026, 12, 4, 23, 50);

      expect(storage.daysUntilGraduation(settings, now: today), 118);
      expect(
        storage.daysUntilGraduation(settings, now: DateTime(2027, 5, 1)),
        0,
      );
    });
  });
}
