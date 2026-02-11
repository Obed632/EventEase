import 'package:flutter/material.dart';
import '../models/event.dart';
import '../database/database_helper.dart';

import '../services/notification_service.dart';
import '../services/alarm_service.dart';


class EventProvider with ChangeNotifier {
  List<Event> _events = [];
  bool _isLoading = false;
  
  // Filtre: 0 = Tout, 1 = Pro, 2 = Perso
  int _filterType = 0; 
  
  // Gestion du badge de notification
  DateTime? _lastNotificationCheck;
  DateTime? get lastNotificationCheck => _lastNotificationCheck;

  void markNotificationsAsRead() {
    _lastNotificationCheck = DateTime.now();
    notifyListeners();
  }

  List<Event> get events {
    if (_filterType == 0) return _events;
    if (_filterType == 1) return _events.where((e) => e.isProfessional).toList();
    return _events.where((e) => !e.isProfessional).toList();
  }

  bool get isLoading => _isLoading;
  int get filterType => _filterType;

  Future<void> loadEvents() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _events = await DatabaseHelper.instance.readAllEvents();
    } catch (e) {
      debugPrint("Erreur lors du chargement des événements: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addEvent(Event event) async {
    try {
      final id = await DatabaseHelper.instance.create(event);
      print("📝 Événement créé avec ID: $id");
      
      // 1. Rappel PERSONNALISÉ
      if (event.reminderTime != null && event.reminderTime!.isAfter(DateTime.now())) {
        await _scheduleAll(id, event.reminderTime!, "Rappel : ${event.title}", "Votre événement approche !");
      }

      // 2. Rappel AUTOMATIQUE : 10 minutes avant
      final tenMinBefore = event.date.subtract(const Duration(minutes: 10));
      if (tenMinBefore.isAfter(DateTime.now())) {
        await _scheduleAll(id + 500000, tenMinBefore, "⏰ Prêt ? 10 min : ${event.title}", "Début dans 10 minutes pile !");
      }

      // 3. Rappel AUTOMATIQUE : DÉBUT
      if (event.date.isAfter(DateTime.now())) {
        await _scheduleAll(id + 1000000, event.date, "🔥 MAINTENANT : ${event.title}", "C'est l'heure ! Ne soyez pas en retard.");
      }
      
      await loadEvents();
    } catch (e) {
      debugPrint("❌ Erreur lors de l'ajout: $e");
    }
  }

  Future<void> deleteEvent(int id) async {
    try {
      await AlarmService().stopAlarm(id); // Stop rappel perso
      await AlarmService().stopAlarm(id + 500000); // Stop 10min avant
      await AlarmService().stopAlarm(id + 1000000); // Stop alarme début
      
      await NotificationService().cancelNotification(id);
      await DatabaseHelper.instance.delete(id);
      _events.removeWhere((element) => element.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint("Erreur lors de la suppression: $e");
    }
  }

  Future<void> updateEvent(Event event) async {
    try {
      if (event.id != null) {
        final id = event.id!;
        // Annuler toutes les anciennes versions
        await AlarmService().stopAlarm(id);
        await AlarmService().stopAlarm(id + 500000);
        await AlarmService().stopAlarm(id + 1000000);
        await NotificationService().cancelNotification(id);
        
        // 1. Reprogrammer Rappel PERSONNALISÉ
        if (event.reminderTime != null && event.reminderTime!.isAfter(DateTime.now())) {
          await _scheduleAll(id, event.reminderTime!, "Rappel : ${event.title}", "Votre événement approche !");
        }

        // 2. Reprogrammer Rappel AUTOMATIQUE : 10 minutes avant
        final tenMinBefore = event.date.subtract(const Duration(minutes: 10));
        if (tenMinBefore.isAfter(DateTime.now())) {
          await _scheduleAll(id + 500000, tenMinBefore, "⏰ Prêt ? 10 min : ${event.title}", "Début dans 10 minutes pile !");
        }

        // 3. Reprogrammer Rappel AUTOMATIQUE : DÉBUT
        if (event.date.isAfter(DateTime.now())) {
          await _scheduleAll(id + 1000000, event.date, "🔥 MAINTENANT : ${event.title}", "C'est l'heure ! Ne soyez pas en retard.");
        }
      }

      await DatabaseHelper.instance.update(event);
      await loadEvents();
    } catch (e) {
      debugPrint("Erreur lors de la modification: $e");
    }
  }

  Future<void> _scheduleAll(int id, DateTime time, String title, String body) async {
    // Programmer l'Alarme (Sonne fort)
    try {
      await AlarmService().scheduleAlarm(
        id: id,
        dateTime: time,
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint("Erreur AlarmService: $e");
    }

    // Programmer la Notification (Affichage système)
    try {
      await NotificationService().scheduleNotification(
        id,
        title,
        body,
        time,
      );
    } catch (e) {
      debugPrint("Erreur NotificationService: $e");
    }
  }

  void setFilter(int type) {
    _filterType = type;
    notifyListeners();
  }
}
