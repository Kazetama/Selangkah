import 'package:flutter/foundation.dart';

import 'models/app_settings.dart';
import 'models/habit_step.dart';
import 'models/journal_note.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

/// Mengelola state utama aplikasi Selangkah agar data dan logika terpusat.
class AppController extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final NotificationService _notifications = NotificationService();

  bool loading = true;
  List<HabitStep> steps = [];
  List<JournalNote> notes = [];
  AppSettings settings = AppSettings.initial();

  int get daysUntilGraduation => _storage.daysUntilGraduation(settings);

  int generateNextNotificationId() => _storage.generateNextNotificationId(steps);

  Future<void> init() async {
    await _notifications.init();
    final sync = await _storage.syncDailyReset();
    notes = await _storage.loadNotes();
    steps = sync.steps;
    settings = sync.settings;
    loading = false;
    notifyListeners();
  }

  Future<void> completeOnboarding(String nickname) async {
    final clean = nickname.trim();
    settings = settings.copyWith(
      nickname: clean.isEmpty ? 'Pejuang' : clean,
      hasCompletedOnboarding: true,
    );
    notifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<void> toggleStep(HabitStep step, bool? checked) async {
    final nextValue = checked ?? false;
    steps = steps
        .map((s) => s.id == step.id ? s.copyWith(isCompletedToday: nextValue) : s)
        .toList();
    settings = _storage.evaluateStreakAfterToggle(steps: steps, settings: settings);
    notifyListeners();
    await _storage.saveSteps(steps);
    await _storage.saveSettings(settings);
  }

  Future<void> saveStep(HabitStep step, {bool isEdit = false}) async {
    steps = isEdit
        ? steps.map((s) => s.id == step.id ? step : s).toList()
        : [...steps, step];
    notifyListeners();
    await _storage.saveSteps(steps);
    await _notifications.scheduleStep(step);
  }

  Future<void> deleteStep(HabitStep step) async {
    steps = steps.where((s) => s.id != step.id).toList();
    settings = _storage.evaluateStreakAfterToggle(steps: steps, settings: settings);
    notifyListeners();
    await _storage.saveSteps(steps);
    await _storage.saveSettings(settings);
    await _notifications.cancelStep(step.notificationId);
  }

  Future<void> addNote(String content) async {
    final note = JournalNote(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
      content: content.trim(),
    );
    notes = [note, ...notes];
    notifyListeners();
    await _storage.saveNotes(notes);
  }

  Future<void> deleteNote(JournalNote note) async {
    notes = notes.where((n) => n.id != note.id).toList();
    notifyListeners();
    await _storage.saveNotes(notes);
  }

  Future<void> updateGraduationDate(DateTime newDate) async {
    settings = settings.copyWith(graduationTarget: newDate);
    notifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<void> sendTestNotification() async {
    await _notifications.showTestNotification();
  }
}
