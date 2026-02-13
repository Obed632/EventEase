import 'package:flutter/material.dart';

class Event {
  final String? id;
  final String title;
  final String description;
  final String location;
  final DateTime date;
  final bool isProfessional;
  final DateTime? reminderTime;
  final String? creatorId;
  final List<Map<String, String>> guests;
  final double? latitude;
  final double? longitude;

  Event({
    this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    required this.isProfessional,
    this.reminderTime,
    this.creatorId,
    this.guests = const [],
    this.latitude,
    this.longitude,
  });

  // Convertir un Event en Map pour Firestore (ou Realtime Database ici)
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'location': location,
      'date': date.toIso8601String(),
      'isProfessional': isProfessional,
      'reminderTime': reminderTime?.toIso8601String(),
      'creatorId': creatorId,
      'guests': guests,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Créer un Event depuis Firestore
  factory Event.fromFirestore(Map<String, dynamic> map, String docId) {
    List<Map<String, String>> guestsList = [];
    if (map['guests'] != null) {
      final List<dynamic> rawGuests = map['guests'];
      guestsList = rawGuests.map((g) => Map<String, String>.from(g)).toList();
    }

    return Event(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      location: map['location'] ?? '',
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      isProfessional: map['isProfessional'] ?? false,
      reminderTime: map['reminderTime'] != null ? DateTime.parse(map['reminderTime']) : null,
      creatorId: map['creatorId'],
      guests: guestsList,
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
    );
  }

  // Convertir un Event en Map pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'location': location,
      'date': date.toIso8601String(),
      'isProfessional': isProfessional ? 1 : 0,
      'reminderTime': reminderTime?.toIso8601String(),
      // creatorId et guests ne sont pas sauvegardés localement pour l'instant (optionnel)
    };
  }

  // Créer un Event depuis une Map (SQLite)
  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id']?.toString(),
      title: map['title'],
      description: map['description'],
      location: map['location'],
      date: DateTime.parse(map['date']),
      isProfessional: map['isProfessional'] == 1,
      reminderTime: map['reminderTime'] != null ? DateTime.parse(map['reminderTime']) : null,
    );
  }

  // Helper pour la couleur (UI)
  Color get categoryColor => isProfessional ? Colors.deepPurple : Colors.green;
}
