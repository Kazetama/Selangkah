import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit_step.dart';

/// Mengelola notifikasi lokal offline menggunakan AlarmManager Android.
class NotificationService {
  static const String _channelId = 'selangkah_reminders';
  static const String _channelName = 'Pengingat Selangkah';
  static const String _channelDescription =
      'Notifikasi pengingat langkah harian dan kebiasaan.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    // Default ke WIB (Asia/Jakarta); bisa menyesuaikan offset lokal perangkat.
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings: initSettings);

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    } catch (_) {
      // Aman di lingkungan test atau platform non-Android.
    }

    _initialized = true;
  }

  NotificationDetails _notificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
    );
    return const NotificationDetails(android: androidDetails);
  }

  /// Menampilkan notifikasi percobaan langsung untuk verifikasi di HP.
  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      id: 999999,
      title: 'Selangkah • Tes Notifikasi',
      body: 'Notifikasi lokal berfungsi dengan baik!',
      notificationDetails: _notificationDetails(),
    );
  }

  /// Membatalkan semua jadwal notifikasi milik satu langkah.
  Future<void> cancelStep(int baseNotificationId) async {
    await init();
    await _plugin.cancel(id: baseNotificationId);
    for (int day = 1; day <= 7; day++) {
      await _plugin.cancel(id: baseNotificationId + day);
    }
  }

  /// Menjadwalkan notifikasi harian atau mingguan sesuai hari aktif langkah.
  Future<void> scheduleStep(HabitStep step) async {
    await init();
    await cancelStep(step.notificationId);

    if (!step.notificationsEnabled) return;

    if (step.isEveryDay) {
      final scheduled = _nextInstanceOfTime(step.hour, step.minute);
      await _plugin.zonedSchedule(
        id: step.notificationId,
        title: 'Selangkah • ${step.category.label}',
        body: step.title,
        scheduledDate: scheduled,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return;
    }

    for (final weekday in step.activeDays) {
      final scheduled =
          _nextInstanceOfWeekdayTime(weekday, step.hour, step.minute);
      await _plugin.zonedSchedule(
        id: step.notificationId + weekday,
        title: 'Selangkah • ${step.category.label}',
        body: step.title,
        scheduledDate: scheduled,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(
    int weekday,
    int hour,
    int minute,
  ) {
    var scheduled = _nextInstanceOfTime(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
