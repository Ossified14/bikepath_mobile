import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/api_client.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    ApiClient.onAuthExpired = _handleExpired;
  }

  String? _token;
  User? _user;
  bool _initialized = false;

  String? get token => _token;
  User? get user => _user;
  bool get initialized => _initialized;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('access_token');

    final rawUser = prefs.getString('user');
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) {
          _user = User.fromJson(decoded);
        }
      } catch (_) {
        _user = null;
      }
    }

    if (_token != null && _token!.isNotEmpty && _user == null) {
      try {
        final data = await ApiClient.get('/user');
        final userMap = _extractUserMap(data);
        if (userMap != null) {
          _user = User.fromJson(userMap);
          await prefs.setString('user', jsonEncode(_user!.toJson()));
        }
      } catch (_) {
        // 401 sudah ditangani ApiClient melalui onAuthExpired
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    final data = await ApiClient.post(
      '/login',
      body: {'email': email, 'password': password},
    );

    final prefs = await SharedPreferences.getInstance();
    if (data is Map<String, dynamic>) {
      final tokenValue = data['token']?.toString();
      final userMap = _extractUserMap(data);

      if (tokenValue != null && tokenValue.isNotEmpty) {
        _token = tokenValue;
        await prefs.setString('access_token', tokenValue);
      }
      if (userMap != null) {
        _user = User.fromJson(userMap);
        await prefs.setString('user', jsonEncode(_user!.toJson()));
      }
    }

    notifyListeners();
    return isAuthenticated;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final data = await ApiClient.post(
      '/register',
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final prefs = await SharedPreferences.getInstance();
    if (data is Map<String, dynamic>) {
      final tokenValue = data['token']?.toString();
      final userMap = _extractUserMap(data);

      if (tokenValue != null && tokenValue.isNotEmpty) {
        _token = tokenValue;
        await prefs.setString('access_token', tokenValue);
      }
      if (userMap != null) {
        _user = User.fromJson(userMap);
        await prefs.setString('user', jsonEncode(_user!.toJson()));
      }
    }

    notifyListeners();
    return isAuthenticated;
  }

  Future<void> logout() async {
    try {
      if (_token != null && _token!.isNotEmpty) {
        await ApiClient.post('/logout');
      }
    } catch (_) {
      // Tetap bersihkan sesi lokal walau request logout gagal
    } finally {
      await _clearSession();
    }
  }

  void _handleExpired() {
    _clearSession();
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('user');
    _token = null;
    _user = null;
    notifyListeners();
  }

  Map<String, dynamic>? _extractUserMap(dynamic data) {
    if (data is! Map<String, dynamic>) return null;
    if (data['user'] is Map<String, dynamic>) {
      return data['user'] as Map<String, dynamic>;
    }
    if (data['data'] is Map<String, dynamic>) {
      return data['data'] as Map<String, dynamic>;
    }
    if (data.containsKey('id') && data.containsKey('email')) {
      return data;
    }
    return null;
  }
}

class AuthScope extends InheritedNotifier<AuthProvider> {
  const AuthScope({
    super.key,
    required AuthProvider provider,
    required super.child,
  }) : super(notifier: provider);

  static AuthProvider of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope tidak ditemukan di widget tree');
    return scope!.notifier!;
  }
}
