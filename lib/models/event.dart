import 'package:flutter/material.dart';

class Event {
  final int? id;
  final String title;
  final String description;
  final String location;
  final DateTime date;
  final bool isProfessional;
  final DateTime? reminderTime; // Quand l'utilisateur veut être rappelé

  Event({
    this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    required this.isProfessional,
    this.reminderTime,
  });

  // Convertir un Event en Map pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'location': location,
      'date': date.toIso8601String(),
      'isProfessional': isProfessional ? 1 : 0, // SQLite ne gère pas les booléens directement
      'reminderTime': reminderTime?.toIso8601String(),
    };
  }

  // Créer un Event depuis une Map (SQLite)
  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id'],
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