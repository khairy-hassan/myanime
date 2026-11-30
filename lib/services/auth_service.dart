import 'dart:convert';

import '../core/local_storage.dart';

enum SignUpResult { created, usernameTaken }

/// Local accounts saved in shared_preferences.
///
/// ⚠️ Saving passwords in shared_preferences is NOT safe. This is only to
/// practice. Real apps use a backend (JWT) and secure storage.
class AuthService {
  AuthService._();

  static const _usersKey = 'users'; // {"username": "password", ...}
  static const _currentUserKey = 'current_user';

  static String? get currentUser =>
      LocalStorage.prefs.getString(_currentUserKey);

  static bool get isLoggedIn => currentUser != null;

  static Map<String, String> _readUsers() {
    final raw = LocalStorage.prefs.getString(_usersKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final e in decoded.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  static Future<SignUpResult> signUp(String username, String password) async {
    final users = _readUsers();
    if (users.containsKey(username)) return SignUpResult.usernameTaken;
    users[username] = password;
    await LocalStorage.prefs.setString(_usersKey, jsonEncode(users));
    return SignUpResult.created;
  }

  /// Returns true and remembers the user when the credentials are correct.
  static Future<bool> logIn(String username, String password) async {
    final users = _readUsers();
    if (users[username] != password) return false;
    await LocalStorage.prefs.setString(_currentUserKey, username);
    return true;
  }

  static Future<void> logOut() =>
      LocalStorage.prefs.remove(_currentUserKey);
}
