import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/event.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('events.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path, 
      version: 4, 
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Ajouter la table users si elle n'existe pas
      const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
      const textType = 'TEXT NOT NULL';
      
      await db.execute('''
CREATE TABLE IF NOT EXISTS users ( 
  id $idType, 
  username $textType UNIQUE,
  email $textType,
  password $textType
  )
''');
    }
    
    if (oldVersion < 3) {
      // Ajouter le champ reminderTime à la table events
      await db.execute('ALTER TABLE events ADD COLUMN reminderTime TEXT');
    }

    if (oldVersion < 4) {
      // Ajouter le champ profilePicture à la table users
      await db.execute('ALTER TABLE users ADD COLUMN profilePicture TEXT');
    }
  }


  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const boolType = 'INTEGER NOT NULL';

    // Table des événements
    await db.execute('''
CREATE TABLE events ( 
  id $idType, 
  title $textType,
  description $textType,
  location $textType,
  date $textType,
  isProfessional $boolType,
  reminderTime TEXT
  )
''');

    // Table des utilisateurs
    await db.execute('''
CREATE TABLE users ( 
  id $idType, 
  username $textType UNIQUE,
  email $textType,
  password $textType,
  profilePicture TEXT
  )
''');
  }

  Future<int> create(Event event) async {
    final db = await instance.database;
    return await db.insert('events', event.toMap());
  }

  Future<Event> readEvent(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'events',
      columns: ['id', 'title', 'description', 'location', 'date', 'isProfessional'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Event.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<Event>> readAllEvents() async {
    final db = await instance.database;
    final result = await db.query('events', orderBy: 'date ASC');
    return result.map((json) => Event.fromMap(json)).toList();
  }

  Future<int> update(Event event) async {
    final db = await instance.database;
    return db.update(
      'events',
      event.toMap(),
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete(
      'events',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }

  // ========== Méthodes pour la gestion des utilisateurs ==========
  
  /// Créer un nouvel utilisateur
  Future<int> createUser({
    required String username,
    required String email,
    required String password,
  }) async {
    final db = await instance.database;
    return await db.insert('users', {
      'username': username,
      'email': email,
      'password': password,
    });
  }

  /// Vérifier si un utilisateur existe déjà
  Future<bool> checkUserExists(String username) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    return result.isNotEmpty;
  }

  /// Authentifier un utilisateur
  Future<Map<String, dynamic>?> authenticateUser({
    required String username,
    required String password,
  }) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  /// Vérifier si un utilisateur existe (par username uniquement)
  Future<bool> userExistsByUsername(String username) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    return result.isNotEmpty;
  }

  /// Mettre à jour le mot de passe
  Future<int> updatePassword(String username, String newPassword) async {
    final db = await instance.database;
    return await db.update(
      'users',
      {'password': newPassword},
      where: 'username = ?',
      whereArgs: [username],
    );
  }

  /// Mettre à jour l'image de profil
  Future<int> updateProfilePicture(String username, String? path) async {
    final db = await instance.database;
    return await db.update(
      'users',
      {'profilePicture': path},
      where: 'username = ?',
      whereArgs: [username],
    );
  }
}
