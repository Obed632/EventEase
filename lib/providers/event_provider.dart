import 'package:flutter/material.dart';
import '../models/event.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/alarm_service.dart';
import 'dart:async';

class EventProvider with ChangeNotifier {
  List<Event> _events = [];
  bool _isLoading = false;
  DatabaseService? _dbService;
  StreamSubscription? _eventSubscription;
  String? _userId;
  
  // Filtre: 0 = Tout, 1 = Pro, 2 = Perso
  int _filterType = 0; 
  
  // Gestion du badge de notification
  DateTime? _lastNotificationCheck;
  DateTime? get lastNotificationCheck => _lastNotificationCheck;

  EventProvider();

  void update(String? uid) {
    if (_userId == uid) return;
    _userId = uid;
    _eventSubscription?.cancel();
    _events = [];
    if (uid != null) {
      _dbService = DatabaseService(userId: uid);
      loadEvents();
    } else {
      _dbService = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }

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

  // Conversion String ID en Int ID pour les notifications
  int _stringToIntId(String? id) {
    if (id == null) return 0;
    return id.hashCode.abs() % 100000;
  }

  Future<void> loadEvents() async {
    if (_dbService == null) return;
    
    _isLoading = true;
    notifyListeners();
    
    _eventSubscription?.cancel();
    _eventSubscription = _dbService!.getEvents().listen((events) {
      _events = events;
      _isLoading = false;
      notifyListeners();
    }, onError: (e) {
      debugPrint("Erreur lors du chargement des événements: $e");
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> addEvent(Event event) async {
    if (_dbService == null) return;
    try {
      final id = await _dbService!.addEvent(event);
      final intId = _stringToIntId(id);
      
      // 1. Rappel PERSONNALISÉ (Alarme + Notification)
      if (event.reminderTime != null && event.reminderTime!.isAfter(DateTime.now())) {
        await _scheduleAll(intId, event.reminderTime!, "Rappel : ${event.title}", "Votre événement approche !");
      }

      // 2. Rappel AUTOMATIQUE : 10 minutes avant (NOTIFICATION SEULEMENT)
      final tenMinBefore = event.date.subtract(const Duration(minutes: 10));
      if (tenMinBefore.isAfter(DateTime.now())) {
        try {
          await NotificationService().scheduleNotification(
            intId + 500000, 
            "⏰ Prêt ? Dans 10 min : ${event.title}", 
            "Votre événement commence bientôt !", 
            tenMinBefore
          );
        } catch (e) {
          debugPrint("Erreur Notification 10min: $e");
        }
      }

      // 3. Rappel AU DÉBUT (Alarme + Notification)
      if (event.date.isAfter(DateTime.now())) {
        await _scheduleAll(intId + 1000000, event.date, "🔥 MAINTENANT : ${event.title}", "C'est l'heure ! Ne soyez pas en retard.");
      }
    } catch (e) {
      debugPrint("❌ Erreur lors de l'ajout: $e");
    }
  }

  Future<void> deleteEvent(String id) async {
    if (_dbService == null) return;
    try {
      final intId = _stringToIntId(id);
      await AlarmService().stopAlarm(intId); 
      await AlarmService().stopAlarm(intId + 1000000); // Pas besoin pour 500000 car pas d'alarme
      await NotificationService().cancelNotification(intId);
      await NotificationService().cancelNotification(intId + 500000);
      await NotificationService().cancelNotification(intId + 1000000);
      await _dbService!.deleteEvent(id);
    } catch (e) {
      debugPrint("Erreur lors de la suppression: $e");
    }
  }

  Future<void> updateEvent(Event event) async {
    if (_dbService == null) return;
    try {
      if (event.id != null) {
        final id = event.id!;
        final intId = _stringToIntId(id);

        // Annuler tout
        await AlarmService().stopAlarm(intId);
        await AlarmService().stopAlarm(intId + 1000000);
        await NotificationService().cancelNotification(intId);
        await NotificationService().cancelNotification(intId + 500000);
        await NotificationService().cancelNotification(intId + 1000000);
        
        // Reprogrammer 1. Personnalisé
        if (event.reminderTime != null && event.reminderTime!.isAfter(DateTime.now())) {
          await _scheduleAll(intId, event.reminderTime!, "Rappel : ${event.title}", "Votre événement approche !");
        }

        // Reprogrammer 2. 10 minutes avant (NOTIFICATION SEULEMENT)
        final tenMinBefore = event.date.subtract(const Duration(minutes: 10));
        if (tenMinBefore.isAfter(DateTime.now())) {
          await NotificationService().scheduleNotification(
            intId + 500000, 
            "⏰ Prêt ? Dans 10 min : ${event.title}", 
            "Votre événement commence bientôt !", 
            tenMinBefore
          );
        }

        // Reprogrammer 3. Au début
        if (event.date.isAfter(DateTime.now())) {
          await _scheduleAll(intId + 1000000, event.date, "🔥 MAINTENANT : ${event.title}", "C'est l'heure ! Ne soyez pas en retard.");
        }
        
        await _dbService!.updateEvent(event);
      }
    } catch (e) {
      debugPrint("Erreur lors de la modification: $e");
    }
  }

  Future<Map<String, String>?> findUserByEmail(String email) async {
    if (_dbService == null) return null;
    return await _dbService!.findUserByEmail(email);
  }

  Future<Event?> getEventById(String id) async {
    // Essayer de trouver localement d'abord
    try {
      return _events.firstWhere((e) => e.id == id);
    } catch (_) {
      // Sinon interroger la DB
      if (_dbService != null) {
        return await _dbService!.getEventById(id);
      }
    }
    return null;
  }

  Future<void> _scheduleAll(int id, DateTime time, String title, String body) async {
    try {
      await AlarmService().scheduleAlarm(id: id, dateTime: time, title: title, body: body);
    } catch (e) {
      debugPrint("Erreur AlarmService: $e");
    }

    try {
      await NotificationService().scheduleNotification(id, title, body, time);
    } catch (e) {
      debugPrint("Erreur NotificationService: $e");
    }
  }

  void setFilter(int type) {
    _filterType = type;
    notifyListeners();
  }
}
