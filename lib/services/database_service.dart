import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../models/event.dart';

class DatabaseService {
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final String userId;

  DatabaseService({required this.userId});

  String get path => "users/$userId/events";

  // Récupérer tous les événements (créés par moi ou où je suis invité)
  Stream<List<Event>> getEvents() {
    return _db.ref(path).onValue.map((event) {
      final snapshot = event.snapshot;
      if (snapshot.value == null) return [];
      
      Map<dynamic, dynamic> values = snapshot.value as Map<dynamic, dynamic>;
      List<Event> eventsList = [];
      
      values.forEach((key, value) {
        final Map<String, dynamic> eventMap = Map<String, dynamic>.from(value);
        eventsList.add(Event.fromFirestore(eventMap, key));
      });
      
      eventsList.sort((a, b) => a.date.compareTo(b.date));
      return eventsList;
    });
  }

  // Trouver un utilisateur par son email
  Future<Map<String, String>?> findUserByEmail(String email) async {
    try {
      final targetEmail = email.toLowerCase().trim();
      // On cherche dans l'annuaire public
      final snapshot = await _db.ref("user_directory").get();

      if (snapshot.exists && snapshot.value != null) {
        final Map<dynamic, dynamic> entries = snapshot.value as Map;
        
        for (var entry in entries.entries) {
          final data = entry.value;
          if (data is Map) {
            final storedEmail = (data['email'] as String?)?.toLowerCase().trim();
            if (storedEmail == targetEmail) {
              return {
                "uid": data['uid']?.toString() ?? entry.key.toString(),
                "email": data['email']?.toString() ?? '',
                "username": data['username']?.toString() ?? '',
              };
            }
          }
        }
      }
    } catch (e) {
      // On relance l'erreur pour que l'UI puisse l'afficher via la SnackBar
      throw Exception("Erreur de recherche : ${e.toString()}");
    }
    return null;
  }

  // Ajouter un événement (ajoute aussi chez les invités)
  Future<String> addEvent(Event event) async {
    // 1. Déterminer l'ID unique de l'événement
    final eventId = _db.ref("events_master").push().key!;
    
    // 2. Créer l'objet event avec le créateur
    final eventWithCreator = Event(
      id: eventId,
      title: event.title,
      description: event.description,
      location: event.location,
      date: event.date,
      isProfessional: event.isProfessional,
      reminderTime: event.reminderTime,
      creatorId: userId,
      guests: event.guests,
    );

    final eventData = eventWithCreator.toFirestore();

    // 3. Écrire chez le créateur
    await _db.ref("users/$userId/events/$eventId").set(eventData);

    // 4. Écrire chez chaque invité
    for (var guest in event.guests) {
      final guestUid = guest['uid'];
      if (guestUid != null && guestUid != userId) {
        await _db.ref("users/$guestUid/events/$eventId").set(eventData);
      }
    }

    return eventId;
  }

  // Mettre à jour un événement
  Future<void> updateEvent(Event event) async {
    if (event.id == null) return;
    
    final eventData = event.toFirestore();
    
    // Mettre à jour chez le créateur
    await _db.ref("users/$userId/events/${event.id}").update(eventData);

    // Mettre à jour chez tous les invités (ceux qui sont déjà là et potentiellement les nouveaux)
    for (var guest in event.guests) {
      final guestUid = guest['uid'];
      if (guestUid != null && guestUid != userId) {
        await _db.ref("users/$guestUid/events/${event.id}").update(eventData);
      }
    }
  }

  // Supprimer un événement
  Future<void> deleteEvent(String id) async {
    // Note: Pour une suppression complète, il faudrait aussi supprimer chez les invités.
    // Pour simplifier ici, on supprime l'entrée locale de l'utilisateur.
    await _db.ref("$path/$id").remove();
  }

  // Récupérer un événement spécifique
  Future<Event?> getEventById(String id) async {
    final snapshot = await _db.ref("$path/$id").get();
    if (snapshot.exists) {
      final Map<String, dynamic> eventMap = Map<String, dynamic>.from(snapshot.value as Map);
      return Event.fromFirestore(eventMap, id);
    }
    return null;
  }
}
