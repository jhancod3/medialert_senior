import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('Error getting local timezone: $e');
      try {
        tz.setLocalLocation(tz.getLocation('America/Lima'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        // Manejar toque en la notificación
      },
    );

    // Crear canal de alta prioridad para alarmas de medicamentos y citas
    const androidChannel = AndroidNotificationChannel(
      'medialert_alarms_channel',
      'Recordatorios MediAlert Senior',
      description: 'Canal de alta prioridad para alarmas de medicamentos y citas médicas',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    _isInitialized = true;
  }

  Future<void> requestPermissions() async {
    try {
      await init();
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
    }
  }

  Future<void> scheduleAlarm({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      await init();
      await requestPermissions();

      if (scheduledDate.isBefore(DateTime.now())) {
        debugPrint('Scheduled date is in the past: $scheduledDate');
        return;
      }

      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);
      debugPrint('Scheduling alarm id $id at $tzDateTime (local)');

      const androidDetails = AndroidNotificationDetails(
        'medialert_alarms_channel',
        'Recordatorios MediAlert Senior',
        channelDescription: 'Alarma de alta prioridad para toma de medicamentos',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
      );

      const details = NotificationDetails(android: androidDetails);

      await _localNotifications.zonedSchedule(
        id,
        title,
        body,
        tzDateTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling alarm id $id: $e');
    }
  }

  Future<void> testImmediateAlarm({
    required String title,
    required String body,
  }) async {
    final testTime = DateTime.now().add(const Duration(seconds: 5));
    await scheduleAlarm(
      id: 999999,
      title: title,
      body: body,
      scheduledDate: testTime,
    );
  }

  Future<void> cancelAlarm(int id) async {
    try {
      await init();
      await _localNotifications.cancel(id);
    } catch (e) {
      debugPrint('Error cancelling alarm id $id: $e');
    }
  }

  Future<void> cancelAll() async {
    try {
      await init();
      await _localNotifications.cancelAll();
    } catch (e) {
      debugPrint('Error cancelling all alarms: $e');
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  service.init();
  return service;
});
