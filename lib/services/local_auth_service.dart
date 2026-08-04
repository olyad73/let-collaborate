import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// A simple service that stores user credentials locally.
/// For production, use secure storage + backend authentication.
class LocalAuthService {
  static const String _usersKey = 'registered_users';
  static const String _currentUserKey = 'current_user_email';

  /// Signs up a new user by storing their credentials locally.
  /// Returns true if successful, false if email already exists.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // Get existing users
    final Map<String, dynamic> users = await _getUsers();

    // Check if email already exists
    if (users.containsKey(email.toLowerCase())) {
      return false; // Email already registered
    }

    // Store new user
    users[email.toLowerCase()] = {
      'name': name,
      'email': email,
      'password': password, // In production, hash this!
      'createdAt': DateTime.now().toIso8601String(),
    };

    await prefs.setString(_usersKey, jsonEncode(users));
    return true;
  }

  /// Signs in a user by checking if their credentials match.
  /// Returns true if successful, false if credentials are incorrect.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    final Map<String, dynamic> users = await _getUsers();
    final String emailKey = email.toLowerCase();

    // Check if user exists
    if (!users.containsKey(emailKey)) {
      return false; // User not found
    }

    // Check if password matches
    final userData = users[emailKey] as Map<String, dynamic>;
    if (userData['password'] != password) {
      return false; // Incorrect password
    }

    // Store current user
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, email);

    return true;
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  /// Gets the currently signed-in user's email.
  Future<String?> getCurrentUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentUserKey);
  }

  /// Gets the currently signed-in user's data.
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final email = await getCurrentUserEmail();
    if (email == null) return null;

    final users = await _getUsers();
    return users[email.toLowerCase()] as Map<String, dynamic>?;
  }

  /// Checks if a user is currently signed in.
  Future<bool> isSignedIn() async {
    final email = await getCurrentUserEmail();
    return email != null;
  }

  /// Internal: Gets all registered users from SharedPreferences.
  Future<Map<String, dynamic>> _getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersJson = prefs.getString(_usersKey);

    if (usersJson == null || usersJson.isEmpty) {
      return {};
    }

    try {
      return jsonDecode(usersJson) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  /// Clears all users (for testing purposes).
  Future<void> clearAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_usersKey);
    await prefs.remove(_currentUserKey);
  }
}
