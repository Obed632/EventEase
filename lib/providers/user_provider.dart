import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class UserProvider extends ChangeNotifier {
  String? _username;
  String? _email;
  String? _profilePicturePath;

  String get username => _username ?? "Utilisateur";
  String get email => _email ?? "non@connecte.com";
  String? get profilePicturePath => _profilePicturePath;
  bool get isLoggedIn => _username != null;

  void setUser(String name, String mail, {String? imagePath}) {
    _username = name;
    _email = mail;
    _profilePicturePath = imagePath;
    notifyListeners();
  }

  Future<void> updateProfilePicture(String? path) async {
    if (_username == null) return;
    _profilePicturePath = path;
    await DatabaseHelper.instance.updateProfilePicture(_username!, path);
    notifyListeners();
  }

  Future<bool> updatePassword(String newPassword) async {
    if (_username == null) return false;
    await DatabaseHelper.instance.updatePassword(_username!, newPassword);
    return true;
  }

  void logout() {
    _username = null;
    _email = null;
    _profilePicturePath = null;
    notifyListeners();
  }
}
