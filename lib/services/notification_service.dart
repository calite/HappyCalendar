import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/event.dart';

class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    if (kIsWeb) {
      return;
    }

    tz.initializeTimeZones();

    final String timeZoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _notificationsPlugin.initialize(initializationSettings);
    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) {
      return;
    }

    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();

    final IOSFlutterLocalNotificationsPlugin? darwinImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    await darwinImplementation?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> rescheduleAllEventNotifications(List<Event> events) async {
    if (kIsWeb) {
      return;
    }

    for (final Event event in events) {
      if (event.id == null) {
        continue;
      }

      await cancelForEvent(event.id!);
      await scheduleForEvent(event);
    }
  }

  Future<void> scheduleForEvent(Event event) async {
    if (kIsWeb || event.id == null) {
      return;
    }

    final tz.TZDateTime? scheduledDate = _nextScheduledDate(event);
    if (scheduledDate == null) {
      return;
    }

    await _notificationsPlugin.zonedSchedule(
      event.id!,
      'Happy Calendar',
      'Today is ${event.name}',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'happy_calendar_events',
          'Event reminders',
          channelDescription: 'Notifications for scheduled events',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents:
          event.repeatAnnually ? DateTimeComponents.dateAndTime : null,
    );
  }

  Future<void> cancelForEvent(int id) async {
    if (kIsWeb) {
      return;
    }

    await _notificationsPlugin.cancel(id);
  }

  tz.TZDateTime? _nextScheduledDate(Event event) {
    final DateTime now = DateTime.now();
    final tz.TZDateTime currentTime = tz.TZDateTime.from(now, tz.local);

    if (event.repeatAnnually) {
      tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        event.date.month,
        event.date.day,
        12,
      );

      if (scheduledDate.isBefore(currentTime)) {
        scheduledDate = tz.TZDateTime(
          tz.local,
          now.year + 1,
          event.date.month,
          event.date.day,
          12,
        );
      }

      return scheduledDate;
    }

    final tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      event.date.year,
      event.date.month,
      event.date.day,
      12,
    );

    if (scheduledDate.isBefore(currentTime)) {
      return null;
    }

    return scheduledDate;
  }
}
