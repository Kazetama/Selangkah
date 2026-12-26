import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_settings.dart';

/// Hasil sinkronisasi jadwal notifikasi Pagi & Malam.
class NotificationSyncResult {
  final bool succeeded;
  final bool usedInexactFallback;

  const NotificationSyncResult({
    required this.succeeded,
    this.usedInexactFallback = false,
  });
}

/// Mengelola notifikasi lokal offline untuk Pengingat Pagi (mulai langkah)
/// dan Pengingat Malam ("Gimana progresmu hari ini?").
class NotificationService {
  static const String _channelId = 'selangkah_daily_checkin';
  static const String _channelName = 'Pengingat Harian Selangkah';
  static const String _channelDescription =
      'Pengingat pagi untuk memulai langkah dan check-in malam progres harian.';

  static const int morningNotificationId = 100;
  static const int eveningNotificationId = 200;
  static const int testNotificationId = 999999;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  Future<void>? _initFuture;
  String _resolvedTimeZoneName = 'Lokal';

  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  String get localTimeZoneLabel {
    final offset = DateTime.now().timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final absOffset = offset.abs();
    final hours = absOffset.inHours.toString().padLeft(2, '0');
    final minutes = (absOffset.inMinutes % 60).toString().padLeft(2, '0');
    return '$_resolvedTimeZoneName (UTC$sign$hours:$minutes)';
  }

  /// Menginisialisasi zona waktu (dataset ringan 10 tahun) & plugin notifikasi
  /// secara idempoten (panggilan bersamaan berbagi satu Future).
  Future<void> init() {
    if (_initialized) return Future<void>.value();
    return _initFuture ??= _doInit();
  }

  Future<void> _doInit() async {
    _configureLocalTimeZone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(settings: initSettings);

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    } catch (_) {
      // Aman di lingkungan test atau platform yang belum mendukung plugin.
    }

    _initialized = true;
  }

  void _configureLocalTimeZone() {
    tz_data.initializeTimeZones();
    final localOffset = DateTime.now().timeZoneOffset;

    // Prioritaskan zona waktu Indonesia lalu cari zona lain dengan offset cocok.
    const preferredZones = [
      'Asia/Jakarta',
      'Asia/Makassar',
      'Asia/Jayapura',
    ];

    for (final zoneName in preferredZones) {
      try {
        final location = tz.getLocation(zoneName);
        if (location.currentTimeZone.offset == localOffset) {
          tz.setLocalLocation(location);
          _resolvedTimeZoneName = zoneName;
          return;
        }
      } catch (_) {
        // Lanjut ke kandidat berikutnya.
      }
    }

    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == localOffset) {
        tz.setLocalLocation(entry.value);
        _resolvedTimeZoneName = entry.key;
        return;
      }
    }

    tz.setLocalLocation(tz.UTC);
    _resolvedTimeZoneName = 'UTC';
  }

  NotificationDetails _notificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  /// Menampilkan contoh notifikasi check-in progres langsung ke perangkat.
  Future<bool> showTestNotification({String? nickname}) async {
    await init();
    final cleanName = nickname?.trim() ?? '';
    final greeting = cleanName.isEmpty
        ? 'Gimana progresmu hari ini?'
        : 'Hai $cleanName, gimana progresmu hari ini?';
    try {
      await _plugin.show(
        id: testNotificationId,
        title: 'Selangkah • $greeting',
        body: 'Yuk catat aktivitas dan langkah kecilmu hari ini!',
        notificationDetails: _notificationDetails(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Menyelaraskan jadwal pengingat Pagi dan pengingat Malam sesuai [settings].
  Future<NotificationSyncResult> syncDailyReminders(
    AppSettings settings,
  ) async {
    await init();

    var usedFallback = false;
    var allSucceeded = true;

    final cleanName = settings.nickname?.trim() ?? '';
    final morningTitle = cleanName.isEmpty
        ? 'Selangkah • Waktunya Melangkah!'
        : 'Selamat pagi, $cleanName!';
    const morningBody =
        'Mulai dari satu langkah kecil hari ini menuju wishlist impianmu.';

    final eveningTitle = cleanName.isEmpty
        ? 'Selangkah • Gimana progresmu hari ini?'
        : 'Hai $cleanName, gimana progresmu hari ini?';
    const eveningBody =
        'Luangkan 1 menit untuk mencatat aktivitas dan kebiasaanmu hari ini.';

    // 1. Pengingat Pagi
    if (settings.morningReminderEnabled) {
      final result = await _scheduleDaily(
        id: morningNotificationId,
        hour: settings.morningReminderHour,
        minute: settings.morningReminderMinute,
        title: morningTitle,
        body: morningBody,
      );
      if (!result.succeeded) allSucceeded = false;
      if (result.usedInexactFallback) usedFallback = true;
    } else {
      await _safeCancel(morningNotificationId);
    }

    // 2. Pengingat Malam ("Gimana progresmu hari ini?")
    if (settings.eveningReminderEnabled) {
      final result = await _scheduleDaily(
        id: eveningNotificationId,
        hour: settings.eveningReminderHour,
        minute: settings.eveningReminderMinute,
        title: eveningTitle,
        body: eveningBody,
      );
      if (!result.succeeded) allSucceeded = false;
      if (result.usedInexactFallback) usedFallback = true;
    } else {
      await _safeCancel(eveningNotificationId);
    }

    return NotificationSyncResult(
      succeeded: allSucceeded,
      usedInexactFallback: usedFallback,
    );
  }

  Future<NotificationSyncResult> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _safeCancel(id);
    final scheduled = computeNextInstance(hour, minute);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return const NotificationSyncResult(succeeded: true);
    } catch (_) {
      // Fallback jika izin Exact Alarm Android 14+ ditolak/belum diberikan.
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduled,
          notificationDetails: _notificationDetails(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        return const NotificationSyncResult(
          succeeded: true,
          usedInexactFallback: true,
        );
      } catch (_) {
        return const NotificationSyncResult(succeeded: false);
      }
    }
  }

  Future<void> _safeCancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Aman di platform non-mobile atau environment test.
    }
  }

  /// Menghitung waktu berikutnya untuk jam:menit harian.
  @visibleForTesting
  tz.TZDateTime computeNextInstance(
    int hour,
    int minute, {
    tz.TZDateTime? referenceNow,
  }) {
    final now = referenceNow ?? tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
