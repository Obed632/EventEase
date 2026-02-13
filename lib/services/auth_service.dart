import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  // Stream pour suivre l'état de connexion
  Stream<User?> get user => _auth.authStateChanges();

  // Inscription
  Future<User?> signUp(String email, String password, String username) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      
      if (result.user != null) {
        // Enregistrer l'utilisateur dans la base pour les recherches
        await _db.ref("users/${result.user!.uid}/profile").set({
          "uid": result.user!.uid,
          "email": email,
          "username": username,
        });
      }
      return result.user;
    } catch (e) {
      debugPrint("Erreur Inscription: $e");
      return null;
    }
  }

  // Connexion
  Future<User?> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } catch (e) {
      debugPrint("Erreur Connexion: $e");
      return null;
    }
  }

  // Déconnexion
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Mettre à jour le profil de l'utilisateur actuel (pour migration/synchro)
  Future<void> updateCurrentUserProfile(String username) async {
    final user = _auth.currentUser;
    if (user != null) {
      final email = user.email!.toLowerCase().trim();
      
      // 1. Profil privé (dans son propre nœud)
      await _db.ref("users/${user.uid}/profile").update({
        "uid": user.uid,
        "email": email,
        "username": username,
      });

      // 2. Annuaire public (lisible par tous, mais modifiable uniquement par le proprio)
      // On utilise un nœud séparé pour les recherches d'amis
      await _db.ref("user_directory/${user.uid}").set({
        "email": email,
        "username": username,
        "uid": user.uid,
      });
    }
  }

  // Récupérer l'utilisateur actuel
  User? get currentUser => _auth.currentUser;

  // Réinitialisation de mot de passe
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }
}
