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
  String? _activeRole; // The role currently being used (e.g. 'client' vs 'user')

  User? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _token != null;
  bool get isLoading => _isLoading;
  String? get activeRole => _activeRole;

  void setActiveRole(String role) {
    if (_user != null && _user!.roles.contains(role)) {
       _activeRole = role;
       // We should also update the main user.role property for compatibility
       // Or rely on activeRole getter in UI.
       // Let's rely on UI using authProvider.activeRole or checking user.role?
       // Ideally, user.role should reflect the active context.
       // But user.role is final.
       // Let's just track _activeRole and use it for navigation decisions.
       
       notifyListeners();
       SharedPreferences.getInstance().then((prefs) {
          prefs.setString('active_role', role);
       });
    }
  }

  Future<void> login(String email, String password, int? companyId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final Map<String, dynamic> body = {
        'email': email,
        'password': password,
      };
      
      if (companyId != null) {
        body['company_id'] = companyId;
      }

      final response = await _apiService.post('login', body);print('Login API Response: $response');

      final token = response['access_token'];
      final user = User.fromJson(response['user']);

      // Only apply state if both token and user parsed correctly
      _token = token;
      _user = user;
      
      // Default active role to primary role
      _activeRole = _user?.role;
      
      print('Auth State Updated: Authenticated=${_token != null}, Role=${_user?.role}, Roles=${_user?.roles}');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await prefs.setString('user_data', jsonEncode(_user!.toJson()));
      if (_activeRole != null) {
         await prefs.setString('active_role', _activeRole!);
      }

    } catch (e) {
      print('LOGIN ERROR: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
      print('Auth Listeners Notified');
    }
  }

  Future<void> register({
    required String name, 
    required String email, 
    required String password, 
    required int companyId,
    String? phone,
    DateTime? birthDate,
  }) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await _apiService.post('register', {
        'name': name,
        'email': email,
        'password': password,
        'company_id': companyId,
        'phone': phone,
        'birth_date': birthDate?.toIso8601String().split('T')[0], // Extract YYYY-MM-DD
      });

      _token = response['access_token'];
       if(response.containsKey('user')) {
          _user = User.fromJson(response['user']);
      }
      
      _activeRole = 'client';
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      if (_user != null) {
        await prefs.setString('user_data', jsonEncode(_user!.toJson()));
      }
      await prefs.setString('active_role', 'client');

      notifyListeners();
      return;
    } catch (e) {
      debugPrint('Registration Error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? name,
    String? email,
    String? phone,
    DateTime? birthDate,
    String? password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final Map<String, dynamic> body = {};
      if (name != null) body['name'] = name;
      if (email != null) body['email'] = email;
      if (phone != null) body['phone'] = phone;
      if (password != null) body['password'] = password;
      if (birthDate != null) body['birth_date'] = birthDate.toIso8601String().split('T')[0];

      final response = await _apiService.put('user/profile', body);
      
      if (response['user'] != null) {
        _user = User.fromJson(response['user']);
        
        // Persist
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', jsonEncode(_user!.toJson()));
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('Update Profile Error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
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
        // Restore active role
        _activeRole = prefs.getString('active_role');
        
        // Validation: If active role not in user roles, reset to primary
        if (_activeRole == null || (_user!.roles.isNotEmpty && !_user!.roles.contains(_activeRole))) {
             _activeRole = _user!.role; // Default to primary
        }
        
        print('Restored User from Cache: ${_user?.email}, Role: ${_user?.role}, Active: $_activeRole');
      } catch (e) {
        print('Failed to restore user from cache: $e');
        await logout(); // Clear corrupt cache
      }
    }
    notifyListeners();
  }
}
