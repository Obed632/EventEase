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

    // Note: Pour iOS, il faut ajouter des configurations supplémentaires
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

    // Initialisation des timezones
    tz.initializeTimeZones();
    try {
      // Le plugin renvoie un objet TimezoneInfo, on utilise toString() pour avoir l'ID
      final dynamic location = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(location.toString()));
    } catch (e) {
      print('Erreur Timezone: $e. Utilisation de UTC par défaut.');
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

    // Vérifier si l'app a été lancée depuis une notification (alors qu'elle était fermée)
    final NotificationAppLaunchDetails? notificationAppLaunchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (notificationAppLaunchDetails?.didNotificationLaunchApp ?? false) {
      if (notificationAppLaunchDetails?.notificationResponse?.payload != null) {
        // On attend un peu que GoRouter soit prêt (main.dart s'en chargera via le callback)
        Future.delayed(const Duration(seconds: 1), () {
          onNotificationTap?.call(notificationAppLaunchDetails!.notificationResponse!.payload);
        });
      }
    }

    // Demander les permissions EXPLICITEMENT
    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // 1. Demander la permission de notification standard (Android 13+)
    print("🔐 DEMANDE DE PERMISSION NOTIFICATIONS...");
    final bool? granted = await androidImplementation?.requestNotificationsPermission();
    print("   ✓ Permission Notifications accordée ? : $granted");
    
    // 2. Vérifier si on peut programmer des alarmes exactes
    try {
      final bool? canScheduleExact = await androidImplementation?.canScheduleExactNotifications();
      print("🔐 VÉRIFICATION ALARMES EXACTES...");
      print("   ✓ Peut programmer des alarmes exactes ? : $canScheduleExact");
      
      if (canScheduleExact == false) {
        print("   ⚠️ ATTENTION: Les alarmes exactes ne sont PAS autorisées !");
        print("   ⚠️ Les notifications programmées ne fonctionneront PAS !");
        print("   💡 Solution: Allez dans Paramètres > Apps > Votre App > Alarmes et rappels");
      }
      
      // 3. Demander la permission pour les alarmes exactes (Android 12+)
      print("🔐 DEMANDE DE PERMISSION ALARMES EXACTES...");
      await androidImplementation?.requestExactAlarmsPermission();
      print("   ✓ Permission Alarmes Exactes: Demande envoyée");
      
      // 4. Re-vérifier après la demande
      final bool? canScheduleExactAfter = await androidImplementation?.canScheduleExactNotifications();
      print("   ✓ Peut programmer des alarmes exactes (après demande) ? : $canScheduleExactAfter");
      
    } catch (e) {
      print("   ❌ Erreur permission alarme: $e");
    }
  }

  Future<void> showNotification(int id, String title, String body, {String? payload}) async {
    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'event_reminders_v2', // Mis à jour v2
          'Rappels Urgents',
          channelDescription: 'Notifications prioritaires pour les événements',
          importance: Importance.max,
          priority: Priority.max, // Priorité Maximale
          showWhen: true,
          fullScreenIntent: true, // Aide à percer le mode veille
          icon: '@mipmap/ic_launcher',
          // sound: par défaut
          // playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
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
      // Convertir en TZDateTime avec le fuseau horaire local
      final scheduledTime = tz.TZDateTime.from(scheduledDate, tz.local);
      final now = tz.TZDateTime.now(tz.local);
      
      print("🔔 PROGRAMMATION NOTIFICATION (ID $id):");
      print("   - Titre: $title");
      print("   - Corps: $body");
      print("   - Heure actuelle: $now");
      print("   - Heure prévue: $scheduledTime");
      print("   - Différence: ${scheduledTime.difference(now).inSeconds} secondes");
      print("   - Fuseau horaire: ${tz.local.name}");
      
      if (scheduledTime.isBefore(now)) {
        print("❌ ERREUR: L'heure programmée est dans le passé !");
        return;
      }

      // Utiliser exactAllowWhileIdle au lieu de alarmClock
      // C'est plus fiable pour les notifications courtes (10-30 secondes)
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'event_reminders_v5', // Nouveau canal v5
            'Rappels Événements',
            channelDescription: 'Notifications pour vos événements programmés',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            ticker: 'Rappel Événement',
            category: AndroidNotificationCategory.reminder,
            enableVibration: true,
            playSound: true,
            showWhen: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, // Mode plus fiable
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      
      print("✅ Notification programmée avec succès !");
      
      // Vérifier immédiatement si elle est bien dans la liste
      final pending = await getPendingNotifications();
      final found = pending.any((n) => n.id == id);
      print("   - Vérification: ${found ? 'TROUVÉE' : 'NON TROUVÉE'} dans la liste");
      print("   - Total notifications en attente: ${pending.length}");
      
      if (pending.isNotEmpty) {
        print("   - Détails des notifications en attente:");
        for (var notif in pending) {
          print("     • ID: ${notif.id}, Titre: ${notif.title}");
        }
      }
      
    } catch (e, stackTrace) {
      print("❌ ERREUR CRITIQUE PLANIFICATION: $e");
      print("   Stack trace: $stackTrace");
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

