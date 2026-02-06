import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  User? _user;
  String? _token;
  bool _isLoading = false;

  User? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _token != null;
  bool get isLoading => _isLoading;

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('login', {
        'email': email,
        'password': password,
      });

      print('Login API Response: $response');

      final token = response['access_token'];
      final user = User.fromJson(response['user']);

      // Only apply state if both token and user parsed correctly
      _token = token;
      _user = user;
      print('Auth State Updated: Authenticated=${_token != null}, Role=${_user?.role}');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await prefs.setString('user_data', jsonEncode(_user!.toJson()));

    } catch (e) {
      print('LOGIN ERROR: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
      print('Auth Listeners Notified');
    }
  }

  Future<void> logout() async {
    try {
      await _apiService.post('logout', {});
    } catch (_) {
      // Ignore if logout fails
    }
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // HARD CLEAR all state
    notifyListeners();
  }

  Future<void> checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final userData = prefs.getString('user_data');
    print('Checking Auth Status: TokenPresent=${_token != null}, DataPresent=${userData != null}');

    if (_token != null && userData != null) {
      try {
        _user = User.fromJson(jsonDecode(userData));
        print('Restored User from Cache: ${_user?.email}, Role: ${_user?.role}');
      } catch (e) {
        print('Failed to restore user from cache: $e');
        await logout(); // Clear corrupt cache
      }
    }
    notifyListeners();
  }
}
