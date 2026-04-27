import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/user.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  /// Hash password using SHA-256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Register a new user
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      // Check if email already exists
      final existingUser = await DatabaseHelper().getUserByEmail(email);
      if (existingUser != null) {
        return {'success': false, 'message': 'Email sudah terdaftar'};
      }

      final hashedPassword = _hashPassword(password);
      final user = User(
        name: name,
        email: email,
        password: hashedPassword,
      );

      final id = await DatabaseHelper().insertUser(user);
      _currentUser = User(
        id: id,
        name: name,
        email: email,
        password: hashedPassword,
      );

      await _saveSession();
      return {'success': true, 'message': 'Registrasi berhasil'};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  /// Login user
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final hashedPassword = _hashPassword(password);
      final user = await DatabaseHelper().loginUser(email, hashedPassword);

      if (user == null) {
        return {'success': false, 'message': 'Email atau password salah'};
      }

      _currentUser = user;
      await _saveSession();
      return {'success': true, 'message': 'Login berhasil'};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  /// Logout user
  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    await prefs.remove('userName');
    await prefs.remove('userEmail');
  }

  /// Save session to SharedPreferences
  Future<void> _saveSession() async {
    if (_currentUser == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('userId', _currentUser!.id!);
    await prefs.setString('userName', _currentUser!.name);
    await prefs.setString('userEmail', _currentUser!.email);
  }

  /// Try to restore session from SharedPreferences
  Future<bool> tryRestoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');
    final userName = prefs.getString('userName');
    final userEmail = prefs.getString('userEmail');

    if (userId != null && userName != null && userEmail != null) {
      _currentUser = User(
        id: userId,
        name: userName,
        email: userEmail,
        password: '', // Not needed to restore
      );
      return true;
    }
    return false;
  }
}
