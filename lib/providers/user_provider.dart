import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _currentUser;
  String? _profilePicturePath;

  UserProvider() {
    _loadProfilePicture();
    _authService.user.listen((user) {
      _currentUser = user;
      notifyListeners();
    });
  }

  Future<void> _loadProfilePicture() async {
    final prefs = await SharedPreferences.getInstance();
    _profilePicturePath = prefs.getString('profile_picture_path');
    notifyListeners();
  }

  String get username => _currentUser?.displayName ?? _currentUser?.email?.split('@')[0] ?? "Utilisateur";
  String get email => _currentUser?.email ?? "non@connecte.com";
  String? get profilePicturePath => _profilePicturePath; // Toujours local ou URL Firestore
  bool get isLoggedIn => _currentUser != null;
  String? get uid => _currentUser?.uid;

  void setUser(User? user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<void> updateProfilePicture(String? path) async {
    _profilePicturePath = path;
    final prefs = await SharedPreferences.getInstance();
    if (path != null) {
      await prefs.setString('profile_picture_path', path);
    } else {
      await prefs.remove('profile_picture_path');
    }
    notifyListeners();
  }

  Future<bool> updatePassword(String newPassword) async {
    try {
      await _currentUser?.updatePassword(newPassword);
      return true;
    } catch (e) {
      debugPrint("Erreur changement mdp: $e");
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
    _profilePicturePath = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('profile_picture_path');
    notifyListeners();
  }
}
