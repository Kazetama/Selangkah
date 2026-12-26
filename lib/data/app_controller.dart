import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/app_settings.dart';
import 'models/daily_log.dart';
import 'models/habit_step.dart';
import 'models/journey_summary.dart';
import 'models/wishlist_item.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

/// Mengelola state utama aplikasi Selangkah secara terpusat dengan:
/// - Memoization O(1) untuk summary, filter jadwal, timeline, dan kontribusi wishlist
/// - ValueNotifier terpisah untuk tema agar MaterialApp tidak ikut rebuild
/// - Startup non-blocking (UI tampil segera, notifikasi disiapkan di latar belakang)
/// - Coalesced / debounced persistence untuk penulisan DailyLog yang cepat & hemat I/O
class AppController extends ChangeNotifier {
  final StorageService _storage;
  final NotificationService _notifications;
  final DateTime Function() _nowProvider;
  final Duration logSaveDebounce;

  /// Notifier khusus tema sehingga perubahan habit/aktivitas tidak memicu rebuild MaterialApp.
  final ValueNotifier<AppThemePreference> themeNotifier =
      ValueNotifier<AppThemePreference>(AppThemePreference.system);

  bool loading = true;
  AppSettings settings;
  List<WishlistItem> wishlists = [];
  List<HabitStep> steps = [];
  Map<String, DailyLog> dailyLogs = {};

  // Cache hasil kalkulasi turunan agar akses dari UI selalu O(1).
  late JourneySummary _cachedSummary;
  List<HabitStep> _cachedTodayScheduledSteps = const [];
  List<HabitStep> _cachedOtherDaySteps = const [];
  int _cachedTodayCompletedScheduledCount = 0;
  Map<String, WishlistItem> _wishlistIndex = const {};
  Map<String, List<HabitStep>> _habitsByWishlist = const {};
  Map<String, int> _wishlistContributions = const {};
  List<DailyLog> _cachedLogsDesc = const [];
  List<DailyLog> _cachedLogsAsc = const [];

  String _activeDateKey;
  int _idSequence = 0;
  bool _disposed = false;

  // Coalesced / debounced write state untuk DailyLog.
  Timer? _logSaveTimer;
  bool _logWriteInFlight = false;
  bool _logDirty = false;
  Completer<void>? _pendingFlushCompleter;

  Future<void>? _backgroundNotificationInit;

  AppController({
    StorageService? storage,
    NotificationService? notifications,
    DateTime Function()? nowProvider,
    this.logSaveDebounce = const Duration(milliseconds: 220),
  })  : _storage = storage ?? StorageService(),
        _notifications = notifications ?? NotificationService(),
        _nowProvider = nowProvider ?? DateTime.now,
        settings = AppSettings.initial(now: (nowProvider ?? DateTime.now)()),
        _activeDateKey = JourneySummary.formatDateKey(
          (nowProvider ?? DateTime.now)(),
        ) {
    _rebuildDerivedCache();
  }

  DateTime get now => _nowProvider();

  DateTime get todayDate {
    final current = now;
    return DateTime(current.year, current.month, current.day);
  }

  String get todayKey => JourneySummary.formatDateKey(todayDate);

  String get localTimeZoneLabel => _notifications.localTimeZoneLabel;

  DailyLog get todayLog =>
      dailyLogs[todayKey] ?? DailyLog.empty(todayKey, now: now);

  JourneySummary get summary => _cachedSummary;

  List<HabitStep> get todayScheduledSteps => _cachedTodayScheduledSteps;

  List<HabitStep> get otherDaySteps => _cachedOtherDaySteps;

  int get todayCompletedScheduledCount => _cachedTodayCompletedScheduledCount;

  @visibleForTesting
  Future<void>? get backgroundNotificationInit => _backgroundNotificationInit;

  bool isStepCompletedToday(String stepId) =>
      todayLog.isHabitCompleted(stepId);

  WishlistItem? wishlistById(String? id) {
    if (id == null || id.isEmpty) return null;
    return _wishlistIndex[id];
  }

  List<HabitStep> habitsForWishlist(String wishlistId) {
    return _habitsByWishlist[wishlistId] ?? const [];
  }

  /// O(1) lookup total langkah/aktivitas yang berkontribusi pada satu wishlist.
  int contributionCountForWishlist(String wishlistId) {
    return _wishlistContributions[wishlistId] ?? 0;
  }

  /// O(1) lookup daftar riwayat harian yang memiliki progres (Hari ke-N).
  List<DailyLog> journeyLogs({bool ascending = false}) {
    return ascending ? _cachedLogsAsc : _cachedLogsDesc;
  }

  int dayNumberForKey(String dateKey) {
    final date = JourneySummary.parseDateKey(dateKey) ?? todayDate;
    return JourneySummary.dayNumberForDate(
      journeyStartDate: settings.journeyStartDate,
      date: date,
    );
  }

  String _nextId(String prefix) {
    _idSequence += 1;
    return '${prefix}_${now.microsecondsSinceEpoch}_$_idSequence';
  }

  void _rebuildDerivedCache() {
    final currentNow = now;
    final currentToday = DateTime(
      currentNow.year,
      currentNow.month,
      currentNow.day,
    );
    final currentTodayKey = JourneySummary.formatDateKey(currentToday);
    _activeDateKey = currentTodayKey;

    // 1. Indeks wishlist (O(W))
    final wishlistMap = <String, WishlistItem>{};
    for (final item in wishlists) {
      wishlistMap[item.id] = item;
    }
    _wishlistIndex = wishlistMap;

    // 2. Filter habit hari ini vs hari lain + pengelompokan per wishlist (O(H))
    final scheduled = <HabitStep>[];
    final others = <HabitStep>[];
    final habitsByWish = <String, List<HabitStep>>{};
    final habitToWishlist = <String, String>{};

    for (final step in steps) {
      if (step.isScheduledForDate(currentToday)) {
        scheduled.add(step);
      } else {
        others.add(step);
      }
      final wId = step.wishlistId;
      if (wId != null && wId.isNotEmpty) {
        (habitsByWish[wId] ??= <HabitStep>[]).add(step);
        habitToWishlist[step.id] = wId;
      }
    }
    _cachedTodayScheduledSteps = List.unmodifiable(scheduled);
    _cachedOtherDaySteps = List.unmodifiable(others);
    _habitsByWishlist = habitsByWish.map(
      (k, v) => MapEntry(k, List.unmodifiable(v)),
    );

    final logToday = dailyLogs[currentTodayKey];
    if (logToday == null) {
      _cachedTodayCompletedScheduledCount = 0;
    } else {
      var done = 0;
      for (final step in scheduled) {
        if (logToday.isHabitCompleted(step.id)) done += 1;
      }
      _cachedTodayCompletedScheduledCount = done;
    }

    // 3. Ringkasan perjalanan, log terurut, & kontribusi wishlist dalam satu lintasan (O(D))
    final activeLogs = <DailyLog>[];
    final contributions = <String, int>{};

    for (final log in dailyLogs.values) {
      if (log.hasProgress) {
        activeLogs.add(log);
      }
      for (final habitId in log.completedHabitIds) {
        final wId = habitToWishlist[habitId];
        if (wId != null) {
          contributions[wId] = (contributions[wId] ?? 0) + 1;
        }
      }
      for (final activity in log.activities) {
        final wId = activity.wishlistId;
        if (wId != null && wId.isNotEmpty) {
          contributions[wId] = (contributions[wId] ?? 0) + 1;
        }
      }
    }

    activeLogs.sort((a, b) => a.dateKey.compareTo(b.dateKey));
    _cachedLogsAsc = List.unmodifiable(activeLogs);
    _cachedLogsDesc = List.unmodifiable(activeLogs.reversed);
    _wishlistContributions = contributions;

    _cachedSummary = JourneySummary.compute(
      settings: settings,
      logs: dailyLogs,
      wishlists: wishlists,
      now: currentNow,
    );
  }

  void _syncThemeNotifier() {
    if (themeNotifier.value != settings.themePreference) {
      themeNotifier.value = settings.themePreference;
    }
  }

  void _safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Muat data lokal secepat mungkin agar layar langsung tampil,
  /// lalu jalankan inisialisasi zona waktu & notifikasi di latar belakang.
  Future<void> init() async {
    try {
      final bundle = await _storage.loadAll(now: now);
      settings = bundle.settings;
      wishlists = bundle.wishlists;
      steps = bundle.steps;
      dailyLogs = bundle.dailyLogs;
      _syncThemeNotifier();
      _rebuildDerivedCache();
    } finally {
      loading = false;
      _safeNotifyListeners();
    }

    // Non-blocking: inisialisasi plugin notifikasi & timezone tanpa menahan layar loading.
    _backgroundNotificationInit = _initNotificationsInBackground();
  }

  Future<void> _initNotificationsInBackground() async {
    final beforeLabel = _notifications.localTimeZoneLabel;
    await _notifications.init();
    if (_disposed) return;

    if (settings.hasCompletedOnboarding) {
      await _notifications.syncDailyReminders(settings);
    }

    if (!_disposed && _notifications.localTimeZoneLabel != beforeLabel) {
      _safeNotifyListeners();
    }
  }

  /// Dipanggil saat aplikasi kembali aktif (resumed) agar pergantian hari
  /// langsung memperbarui tampilan Hari Ini, Hari ke-N, dan streak.
  void refreshCurrentDate() {
    final currentKey = todayKey;
    if (currentKey != _activeDateKey) {
      _rebuildDerivedCache();
      _safeNotifyListeners();
    }
  }

  Future<NotificationSyncResult> completeOnboarding({
    required String nickname,
    String? firstWishlistTitle,
    HabitCategory firstWishlistCategory = HabitCategory.general,
    DateTime? firstWishlistTargetDate,
    String? firstHabitTitle,
    required bool morningEnabled,
    required int morningHour,
    required int morningMinute,
    required bool eveningEnabled,
    required int eveningHour,
    required int eveningMinute,
  }) async {
    final cleanName = nickname.trim();
    final today = todayDate;

    settings = settings.copyWith(
      nickname: cleanName.isEmpty ? 'Pejuang' : cleanName,
      hasCompletedOnboarding: true,
      journeyStartDate: today,
      morningReminderEnabled: morningEnabled,
      morningReminderHour: morningHour,
      morningReminderMinute: morningMinute,
      eveningReminderEnabled: eveningEnabled,
      eveningReminderHour: eveningHour,
      eveningReminderMinute: eveningMinute,
    );

    String? createdWishlistId;
    final cleanWishlist = firstWishlistTitle?.trim() ?? '';
    if (cleanWishlist.isNotEmpty) {
      createdWishlistId = _nextId('wish');
      wishlists = [
        WishlistItem(
          id: createdWishlistId,
          title: cleanWishlist,
          category: firstWishlistCategory,
          targetDate: firstWishlistTargetDate,
          createdAt: now,
        ),
        ...wishlists,
      ];
    }

    final cleanHabit = firstHabitTitle?.trim() ?? '';
    if (cleanHabit.isNotEmpty) {
      steps = [
        ...steps,
        HabitStep(
          id: _nextId('habit'),
          title: cleanHabit,
          category: firstWishlistCategory,
          wishlistId: createdWishlistId,
          createdAt: now,
        ),
      ];
    }

    _rebuildDerivedCache();
    _safeNotifyListeners();

    await Future.wait([
      _storage.saveSettings(settings),
      if (cleanWishlist.isNotEmpty) _storage.saveWishlists(wishlists),
      if (cleanHabit.isNotEmpty) _storage.saveSteps(steps),
    ]);
    return _notifications.syncDailyReminders(settings);
  }

  // -------------------- WISHLIST --------------------

  Future<void> saveWishlist(WishlistItem item, {bool isEdit = false}) async {
    final withId =
        item.id.isEmpty ? item.copyWith(id: _nextId('wish')) : item;
    wishlists = isEdit
        ? wishlists.map((w) => w.id == withId.id ? withId : w).toList()
        : [withId, ...wishlists];
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveWishlists(wishlists);
  }

  Future<void> toggleWishlistAchieved(WishlistItem item) async {
    final nextAchieved = !item.isAchieved;
    final updated = item.copyWith(
      isAchieved: nextAchieved,
      achievedAt: nextAchieved ? now : null,
      clearAchievedAt: !nextAchieved,
    );
    wishlists = wishlists.map((w) => w.id == item.id ? updated : w).toList();
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveWishlists(wishlists);
  }

  Future<void> deleteWishlist(WishlistItem item) async {
    wishlists = wishlists.where((w) => w.id != item.id).toList();
    var stepsChanged = false;
    steps = steps.map((s) {
      if (s.wishlistId == item.id) {
        stepsChanged = true;
        return s.copyWith(clearWishlistId: true);
      }
      return s;
    }).toList();

    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveWishlists(wishlists);
    if (stepsChanged) {
      await _storage.saveSteps(steps);
    }
  }

  Future<void> restoreWishlist(WishlistItem item) async {
    if (wishlists.any((w) => w.id == item.id)) return;
    wishlists = [item, ...wishlists];
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveWishlists(wishlists);
  }

  // -------------------- HABIT HARIAN --------------------

  Future<void> saveStep(HabitStep step, {bool isEdit = false}) async {
    final withId =
        step.id.isEmpty ? step.copyWith(id: _nextId('habit')) : step;
    steps = isEdit
        ? steps.map((s) => s.id == withId.id ? withId : s).toList()
        : [...steps, withId];
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveSteps(steps);
  }

  Future<void> deleteStep(HabitStep step) async {
    steps = steps.where((s) => s.id != step.id).toList();
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveSteps(steps);
  }

  Future<void> restoreStep(HabitStep step) async {
    if (steps.any((s) => s.id == step.id)) return;
    steps = [...steps, step];
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveSteps(steps);
  }

  Future<void> toggleStepForDate(
    HabitStep step,
    bool checked, {
    String? dateKey,
  }) async {
    final key = dateKey ?? todayKey;
    final currentLog = dailyLogs[key] ?? DailyLog.empty(key, now: now);

    final nextIds = List<String>.from(currentLog.completedHabitIds);
    final nextSnapshots =
        Map<String, String>.from(currentLog.completedHabitSnapshots);

    if (checked) {
      if (!nextIds.contains(step.id)) {
        nextIds.add(step.id);
      }
      nextSnapshots[step.id] = step.title;
    } else {
      nextIds.remove(step.id);
      nextSnapshots.remove(step.id);
    }

    await _putDailyLog(
      currentLog.copyWith(
        completedHabitIds: nextIds,
        completedHabitSnapshots: nextSnapshots,
        updatedAt: now,
      ),
    );
  }

  // -------------------- LOG AKTIVITAS & CHECK-IN HARIAN --------------------

  Future<void> addActivity({
    required String title,
    String? dateKey,
    String? wishlistId,
  }) async {
    final clean = title.trim();
    if (clean.isEmpty) return;

    final key = dateKey ?? todayKey;
    final currentLog = dailyLogs[key] ?? DailyLog.empty(key, now: now);
    final activity = DailyActivity(
      id: _nextId('act'),
      title: clean,
      createdAt: now,
      wishlistId: wishlistId,
    );

    await _putDailyLog(
      currentLog.copyWith(
        activities: [...currentLog.activities, activity],
        updatedAt: now,
      ),
    );
  }

  Future<void> deleteActivity({
    required String dateKey,
    required String activityId,
  }) async {
    final currentLog = dailyLogs[dateKey];
    if (currentLog == null) return;

    final nextActivities =
        currentLog.activities.where((a) => a.id != activityId).toList();
    await _putDailyLog(
      currentLog.copyWith(
        activities: nextActivities,
        updatedAt: now,
      ),
    );
  }

  Future<void> updateDailyCheckIn({
    String? dateKey,
    required String reflection,
    DailyMood? mood,
    bool clearMood = false,
  }) async {
    final key = dateKey ?? todayKey;
    final currentLog = dailyLogs[key] ?? DailyLog.empty(key, now: now);

    await _putDailyLog(
      currentLog.copyWith(
        reflection: reflection.trim(),
        mood: mood,
        clearMood: clearMood,
        updatedAt: now,
      ),
    );
  }

  Future<void> _putDailyLog(DailyLog log) async {
    final nextMap = Map<String, DailyLog>.from(dailyLogs);
    if (log.hasProgress || log.mood != null) {
      nextMap[log.dateKey] = log;
    } else {
      nextMap.remove(log.dateKey);
    }
    dailyLogs = nextMap;
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _scheduleDailyLogsSave();
  }

  /// Menggabungkan penulisan cepat ke disk agar interaksi beruntun tetap instan.
  Future<void> _scheduleDailyLogsSave() {
    _logDirty = true;
    if (logSaveDebounce <= Duration.zero) {
      return _drainDailyLogsWrites();
    }

    _logSaveTimer?.cancel();
    _pendingFlushCompleter ??= Completer<void>();
    _logSaveTimer = Timer(logSaveDebounce, () {
      _drainDailyLogsWrites();
    });
    return Future<void>.value();
  }

  /// Memaksa penyimpanan seluruh perubahan DailyLog yang masih tertunda
  /// (dipanggil saat app masuk background/paused atau sebelum ditutup).
  Future<void> flushPendingSaves() {
    _logSaveTimer?.cancel();
    _logSaveTimer = null;
    if (!_logDirty && !_logWriteInFlight) {
      final pending = _pendingFlushCompleter;
      if (pending != null && !pending.isCompleted) {
        pending.complete();
      }
      _pendingFlushCompleter = null;
      return Future<void>.value();
    }
    return _drainDailyLogsWrites();
  }

  Future<void> _drainDailyLogsWrites() async {
    if (_logWriteInFlight) {
      return _pendingFlushCompleter?.future ?? Future<void>.value();
    }
    _logWriteInFlight = true;
    final completer = _pendingFlushCompleter ??= Completer<void>();
    try {
      while (_logDirty) {
        _logDirty = false;
        final snapshot = Map<String, DailyLog>.from(dailyLogs);
        await _storage.saveDailyLogs(snapshot);
      }
    } finally {
      _logWriteInFlight = false;
      if (!completer.isCompleted) {
        completer.complete();
      }
      if (identical(_pendingFlushCompleter, completer)) {
        _pendingFlushCompleter = null;
      }
    }
  }

  // -------------------- PENGATURAN & NOTIFIKASI --------------------

  Future<void> updateNickname(String nickname) async {
    final clean = nickname.trim();
    if (clean.isEmpty) return;
    settings = settings.copyWith(nickname: clean);
    _safeNotifyListeners();
    await _storage.saveSettings(settings);
    await _notifications.syncDailyReminders(settings);
  }

  Future<void> updateJourneyStartDate(DateTime newStartDate) async {
    final normalized =
        DateTime(newStartDate.year, newStartDate.month, newStartDate.day);
    settings = settings.copyWith(journeyStartDate: normalized);
    _rebuildDerivedCache();
    _safeNotifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<NotificationSyncResult> updateMorningReminder({
    bool? enabled,
    int? hour,
    int? minute,
  }) async {
    settings = settings.copyWith(
      morningReminderEnabled: enabled ?? settings.morningReminderEnabled,
      morningReminderHour: hour ?? settings.morningReminderHour,
      morningReminderMinute: minute ?? settings.morningReminderMinute,
    );
    _safeNotifyListeners();
    await _storage.saveSettings(settings);
    return _notifications.syncDailyReminders(settings);
  }

  Future<NotificationSyncResult> updateEveningReminder({
    bool? enabled,
    int? hour,
    int? minute,
  }) async {
    settings = settings.copyWith(
      eveningReminderEnabled: enabled ?? settings.eveningReminderEnabled,
      eveningReminderHour: hour ?? settings.eveningReminderHour,
      eveningReminderMinute: minute ?? settings.eveningReminderMinute,
    );
    _safeNotifyListeners();
    await _storage.saveSettings(settings);
    return _notifications.syncDailyReminders(settings);
  }

  Future<void> updateThemePreference(AppThemePreference preference) async {
    if (settings.themePreference == preference) return;
    settings = settings.copyWith(themePreference: preference);
    _syncThemeNotifier();
    _safeNotifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<bool> sendTestNotification() {
    return _notifications.showTestNotification(nickname: settings.nickname);
  }

  @override
  void dispose() {
    _disposed = true;
    _logSaveTimer?.cancel();
    _logSaveTimer = null;
    if (_logDirty && !_logWriteInFlight) {
      unawaited(_drainDailyLogsWrites());
    }
    themeNotifier.dispose();
    super.dispose();
  }
}
