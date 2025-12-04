import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

typedef NotificationActionHandler = FutureOr<void> Function(String habitId);

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _tzInitialized = false;
  bool _available = true;

  NotificationActionHandler? onCheckIn;
  NotificationActionHandler? onSkip;

  Future<void> init() async {
    if (_initialized) return;
    if (!_tzInitialized) {
      tz.initializeTimeZones();
      _tzInitialized = true;
    }
    final androidInit = const AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          'habit_actions',
          actions: [
            DarwinNotificationAction.plain('CHECK_IN', 'Check in'),
            DarwinNotificationAction.plain('SKIP', 'Skip'),
            DarwinNotificationAction.plain('OPEN_APP', 'Open app'),
          ],
        ),
      ],
    );
    try {
      await _plugin.initialize(
        InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final payload = response.payload;
          if (payload == null) return;
          switch (response.actionId) {
            case 'CHECK_IN':
              onCheckIn?.call(payload);
              break;
            case 'SKIP':
              onSkip?.call(payload);
              break;
            default:
              onCheckIn?.call(payload);
          }
        },
      );
      _initialized = true;
    } on MissingPluginException {
      _available = false;
      debugPrint(
        'Local notifications plugin not available on this platform/build.',
      );
    }
  }

  Future<bool> requestPermissions() async {
    if (!_available) return false;
    final ios = await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true) ??
        true;
    return ios;
  }

  Future<void> scheduleHabitReminder({
    required String habitId,
    required String title,
    required DateTime startTime,
  }) async {
    if (!_available) return;
    if (!_initialized) await init();
    final scheduled = tz.TZDateTime.from(startTime, tz.local);
    await _plugin.zonedSchedule(
      habitId.hashCode,
      title,
      'Time to check in',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Habit reminders',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            AndroidNotificationAction('CHECK_IN', 'Check in'),
            AndroidNotificationAction('SKIP', 'Skip'),
          ],
        ),
        iOS: DarwinNotificationDetails(categoryIdentifier: 'habit_actions'),
      ),
      payload: habitId,
      androidAllowWhileIdle: true,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelHabitReminder(String habitId) async {
    if (!_available) return;
    if (!_initialized) await init();
    await _plugin.cancel(habitId.hashCode);
  }
}
