import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

String _hashPassword(String password) =>
    sha256.convert(utf8.encode(password)).toString();

/// Application-wide session state.
///
/// Holds the currently logged-in [AppUser] and persists only the user's id
/// in SharedPreferences so the session survives restarts; profile data is
/// always re-read from the database, keeping a single source of truth.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService() {
    debugPrint('========== AuthProvider CREATED');
  }

  static const String _sessionKey = 'sunfound.userId';

  final AuthService _service;
  AppUser? _user;

  /// The logged-in user, or null when signed out.
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Restores the session from SharedPreferences on app start.
  Future<void> tryRestoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(_sessionKey);
      if (userId != null) {
        _user = await _service.getUserById(userId);
      }
    } catch (e) {
      debugPrint(
        'SunFound: could not restore session ($e) — starting logged out.',
      );
      _user = null;
    }
  }

  /// Attempts to log in; returns true on success.
  Future<bool> login(String email, String password) async {
    final user = await _service.login(email, password);
    if (user == null) return false;
    _user = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, user.id!);
    notifyListeners();
    return true;
  }

  /// Registers a new account (the user still logs in afterwards).
  // Future<RegisterResult> register({
  //   required String fullName,
  //   required String studentId,
  //   required String email,
  //   required String password,
  // }) => _service.register(
  //   fullName: fullName,
  //   studentId: studentId,
  //   email: email,
  //   passwordHash: _hashPassword(password),
  // );
  Future<RegisterResult> register({
    required String fullName,
    required String studentId,
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('AuthProvider.register called');

      final hash = _hashPassword(password);

      debugPrint('Password hashed: $hash');
      debugPrint('SERVICE TYPE: ${_service.runtimeType}');

      final result = await _service.register(
        fullName: fullName,
        studentId: studentId,
        email: email,
        passwordHash: hash,
      );

      debugPrint('AuthProvider result: $result');

      return result;
    } catch (e, stack) {
      // debugPrint('==========AUTH PROVIDER ERROR: $e');
      // debugPrint(stack.toString());

      // return RegisterResult.failure;
      debugPrint('==========AUTH PROVIDER ERROR: $e');
      debugPrint('===========STACK: $stack');

      rethrow; // <-- temporarily add this
    }
  }

  /// Clears the session and the persisted user id.
  Future<void> logout() async {
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    notifyListeners();
  }
}
