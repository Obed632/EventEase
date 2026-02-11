import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';

class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  /// Initialisation du service (à appeler dans main.dart)
  Future<void> init() async {
    await Alarm.init();
    print("🔔 AlarmService initialisé");
    
    // Configurer le listener pour les alarmes qui sonnent
    Alarm.ringStream.stream.listen((alarmSettings) {
      print("🔔 DRIIIIING ! Alarme ID ${alarmSettings.id} sonne !");
      // Ici on pourrait ajouter une logique supplémentaire si nécessaire
    });
  }

  /// Programmer une alarme
  Future<void> scheduleAlarm({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
    String? audioPath, // Chemin vers un fichier audio asset (ex: 'assets/alarm.mp3')
    bool loopAudio = true,
    bool vibrate = true,
    double volume = 0.8,
  }) async {
    
    // Configuration de l'alarme
    final alarmSettings = AlarmSettings(
      id: id,
      dateTime: dateTime,
      // Utiliser le son par défaut du système si audioPath est null
      assetAudioPath: audioPath, 
      loopAudio: loopAudio,
      vibrate: vibrate,
      // Paramètres de notification (titre, corps, etc.)
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: 'Arrêter l\'alarme',
        icon: 'notification_icon', // Assurez-vous d'avoir une icône de notif ou utilisez @mipmap/ic_launcher
      ),
      // Paramètres de volume
      volumeSettings: VolumeSettings.fade(
        volume: volume,
        fadeDuration: const Duration(seconds: 3), // Fondu de 3 secondes
        volumeEnforced: true,
      ),
      warningNotificationOnKill: true, // Très important pour iOS
      androidFullScreenIntent: true, // Force l'écran à s'allumer sur Android
    );

    // Arrêter l'alarme si elle existe déjà pour éviter les conflits
    try {
      await Alarm.stop(id);
    } catch (e) {
      // Ignorer si l'alarme n'existe pas
    }

    // Programmer la nouvelle alarme
    await Alarm.set(alarmSettings: alarmSettings);
    
    print("✅ Alarme programmée : ID $id à $dateTime");
  }

  /// Arrêter une alarme spécifique
  Future<void> stopAlarm(int id) async {
    await Alarm.stop(id);
    print("🛑 Alarme ID $id arrêtée");
  }
  
  /// Arrêter toutes les alarmes
  Future<void> stopAll() async {
    await Alarm.stopAll();
    print("🛑 Toutes les alarmes ont été arrêtées");
  }

  /// Vérifier si une alarme est active
  Future<bool> isAlarmActive(int id) async {
    return Alarm.isRinging(id);
  }
  
  /// Obtenir toutes les alarmes programmées
  Future<List<AlarmSettings>> getScheduledAlarms() {
    return Alarm.getAlarms();
  }
}
