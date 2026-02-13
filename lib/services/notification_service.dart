import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final NotificationService _notificationService = NotificationService._internal();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  // Callback pour la navigation
  Function(String?)? onNotificationTap;

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    tz.initializeTimeZones();
    try {
      // FlutterTimezone v5 renvoie un objet TimezoneInfo, on utilise toString() pour avoir le nom du fuseau
      final dynamic locationInfo = await FlutterTimezone.getLocalTimezone();
      final String currentTimeZone = locationInfo.toString();
      tz.setLocalLocation(tz.getLocation(currentTimeZone));
      print("🌍 Fuseau horaire défini sur : $currentTimeZone");
    } catch (e) {
      print('Erreur Timezone: $e. Fallback sur UTC.');
      tz.setLocalLocation(tz.getLocation('UTC')); 
    }

    // Initialiser avec gestion des clics
    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          onNotificationTap?.call(response.payload);
        }
      },
    );

    // Demander les permissions EXPLICITEMENT
    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();
  }

  Future<void> showNotification(int id, String title, String body, {String? payload}) async {
    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'event_reminders_v7', // Nouveau canal v7
          'Rappels Événements',
          channelDescription: 'Canal pour les notifications instantanées',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          icon: '@mipmap/ic_launcher',
          enableVibration: true,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> scheduleNotification(
    int id, 
    String title, 
    String body, 
    DateTime scheduledDate,
    {String? payload}
  ) async {
    try {
      final scheduledTime = tz.TZDateTime.from(scheduledDate, tz.local);
      final now = tz.TZDateTime.now(tz.local);
      
      if (scheduledTime.isBefore(now)) {
        print("⚠️ Impossible de programmer dans le passé (ID $id)");
        return;
      }

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'event_reminders_v7',
            'Rappels Programmés',
            channelDescription: 'Notifications pour vos événements à venir',
            importance: Importance.max,
            priority: Priority.high,
            enableVibration: true,
            playSound: true,
            showWhen: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
      print("✅ Notification programmée (ID $id) pour : $scheduledTime");
    } catch (e) {
      print("❌ Erreur planification: $e");
    } 
  }

  // Annuler une notification programmée
  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // Annuler toutes les notifications
  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }

  // Obtenir toutes les notifications programmées
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }
}

