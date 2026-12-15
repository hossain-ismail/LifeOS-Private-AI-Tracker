import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminders.dart';

/// Daily reminders on the phone, using the notifications package. Reminders
/// are "inexact": the phone may show one a few minutes late. That needs no
/// special permission and saves battery.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({
    required this.timezoneId,
    required this.channelName,
    required this.channelDescription,
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? now,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _now = now ?? DateTime.now;

  /// The user's time zone (read when planning, so a change is followed).
  final String Function() timezoneId;
  final String Function() channelName;
  final String Function() channelDescription;
  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _now;

  bool _ready = false;

  static const _channelId = 'medicine_reminders';

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked for when the user turns a reminder on, not at
        // launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ??
          await android.areNotificationsEnabled() ??
          false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> isAllowed() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null)
      return await android.areNotificationsEnabled() ?? false;
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final p = await ios.checkPermissions();
      return p?.isEnabled ?? false;
    }
    return false;
  }

  /// The next moment [minutesOfDay] happens on the user's clock, today if
  /// it is still ahead, otherwise tomorrow.
  @visibleForTesting
  tz.TZDateTime nextOccurrence(int minutesOfDay) {
    final zone = tz.getLocation(timezoneId());
    final now = tz.TZDateTime.from(_now(), zone);
    var at = tz.TZDateTime(
      zone,
      now.year,
      now.month,
      now.day,
      minutesOfDay ~/ 60,
      minutesOfDay % 60,
    );
    if (!at.isAfter(now)) {
      at = tz.TZDateTime(
        zone,
        now.year,
        now.month,
        now.day + 1,
        minutesOfDay ~/ 60,
        minutesOfDay % 60,
      );
    }
    return at;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    if (reminders.isEmpty) return;
    // Do not plan anything the phone will not show.
    if (!await isAllowed()) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName(),
        channelDescription: channelDescription(),
        importance: Importance.high,
        priority: Priority.high,
        // A medicine's name is private: hide it on the lock screen.
        visibility: NotificationVisibility.private,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: nextOccurrence(r.minutesOfDay),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }
}
