import 'package:flutter/material.dart';
import '../models/user.dart';

class UserSession extends ChangeNotifier {
  User? _currentUser;

  User? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  void clearUser() {
    _currentUser = null;
    notifyListeners();
  }

  void updateUserInfo({
    int? id,
    String? username,
    String? phoneNumber,
    // Removed biometricEnabled parameter
  }) {
    if (_currentUser != null) {
      _currentUser = User(
        id: id ?? _currentUser!.id,
        username: username ?? _currentUser!.username,
        phoneNumber: phoneNumber ?? _currentUser!.phoneNumber,
        // Removed biometricEnabled parameter
      );
      notifyListeners();
    }
  }
}