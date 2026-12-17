import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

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

  Future<void> scheduleAlarm({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      await init();

      if (scheduledDate.isBefore(DateTime.now())) return;

      final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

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
    } catch (_) {
      // Fallback si el dispositivo no permite alarmas exactas o error de programación
    }
  }

  Future<void> cancelAlarm(int id) async {
    try {
      await init();
      await _localNotifications.cancel(id);
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    try {
      await init();
      await _localNotifications.cancelAll();
    } catch (_) {}
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  service.init();
  return service;
});
