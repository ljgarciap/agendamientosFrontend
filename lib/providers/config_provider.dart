import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class ConfigProvider with ChangeNotifier {
  final ApiService _api = ApiService();
  
  // Default values
  String _appName = 'Agendamientos';
  String _companyName = 'SoftClass';
  String _aboutUs = 'Bienvenido a nuestra plataforma de agendamientos.';
  String _logoUrl = ''; 
  Color _primaryColor = Colors.deepPurple;
  Color _secondaryColor = Colors.teal; // Default secondary
  Color _backgroundColor = Colors.white; // Default background
  
  int? _selectedCompanyId; // Track selected company
  List<dynamic> _availableCompanies = [];
  
  bool _isLoading = false;

  // Getters
  String get appName => _appName;
  String get companyName => _companyName;
  String get aboutUs => _aboutUs;
  String get logoUrl => _logoUrl;
  Color get primaryColor => _primaryColor;
  Color get secondaryColor => _secondaryColor;
  Color get backgroundColor => _backgroundColor;
  bool get isLoading => _isLoading;
  int? get selectedCompanyId => _selectedCompanyId;
  List<dynamic> get availableCompanies => _availableCompanies;

  // Fetch list of companies for selection screen
  Future<void> fetchCompanies() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _api.get('companies'); // Returns List
      if (response is List) {
        _availableCompanies = response;
      }
      await _loadRecentCompanies();
    } catch (e) {
      debugPrint('Error fetching companies: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Select a company and load its config
  Future<void> selectCompany(int id) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Save as recent if changed or first time
      await _saveRecentCompany(id);
      
      _selectedCompanyId = id; 
      final response = await _api.get('companies/$id');
      
      if (response is Map<String, dynamic>) {
        debugPrint('ConfigProvider: Response for company $id: $response'); // DEBUG
        if (response.containsKey('name')) {
             _appName = response['name'];
             _companyName = response['name']; 
        }
        if (response.containsKey('about_us')) _aboutUs = response['about_us'] ?? '';
        if (response.containsKey('logo_url')) _logoUrl = response['logo_url'] ?? '';
        
        if (response.containsKey('primary_color_hex')) {
          _primaryColor = _hexToColor(response['primary_color_hex']);
          debugPrint('ConfigProvider: Parsed Primary Color: $_primaryColor'); // DEBUG
        }
        if (response.containsKey('secondary_color_hex')) {
          _secondaryColor = _hexToColor(response['secondary_color_hex'], defaultColor: Colors.teal);
        }
        if (response.containsKey('background_color_hex')) {
          debugPrint('ConfigProvider: Found bg hex: ${response['background_color_hex']}'); // DEBUG
          _backgroundColor = _hexToColor(response['background_color_hex'], defaultColor: Colors.white);
          debugPrint('ConfigProvider: Parsed Background Color: $_backgroundColor'); // DEBUG
        } else {
           debugPrint('ConfigProvider: No background_color_hex key found'); // DEBUG
        }
      }
    } catch (e) {
      debugPrint('Error fetching company config: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void clearSelection() {
     _selectedCompanyId = null;
     _appName = 'Agendamientos';
     _companyName = 'SoftClass';
     _aboutUs = 'Bienvenido a nuestra plataforma de agendamientos.';
     _logoUrl = '';
     _primaryColor = Colors.deepPurple;
     _secondaryColor = Colors.teal;
     _backgroundColor = Colors.white;
     notifyListeners();
  }

  // Recent Companies Logic
  List<int> _recentCompanyIds = [];
  List<dynamic> get recentCompanies {
      if (_availableCompanies.isEmpty) return [];
      return _availableCompanies.where((c) => _recentCompanyIds.contains(c['id'])).toList();
  }

  Future<void> _loadRecentCompanies() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? recent = prefs.getStringList('recent_company_ids');
    if (recent != null) {
      _recentCompanyIds = recent.map((e) => int.parse(e)).toList();
      notifyListeners();
    }
  }

  Future<void> _saveRecentCompany(int id) async {
    // Remove if exists to move to top
    _recentCompanyIds.remove(id);
    // Add to top
    _recentCompanyIds.insert(0, id);
    // Limit to 5
    if (_recentCompanyIds.length > 5) {
      _recentCompanyIds = _recentCompanyIds.sublist(0, 5);
    }
    
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_company_ids', _recentCompanyIds.map((e) => e.toString()).toList());
  }

  Color _hexToColor(String? hexString, {Color defaultColor = Colors.deepPurple}) {
    if (hexString == null) return defaultColor;
    try {
      final buffer = StringBuffer();
      // Validate format 0xFF... or #... or just hex
      String hexParams = hexString.replaceAll("#", "");
      if (hexParams.startsWith("0x")) {
         hexParams = hexParams.substring(2);
      }
      
      if (hexParams.length == 6) {
        buffer.write('FF');
        buffer.write(hexParams);
      } else if (hexParams.length == 8) {
        buffer.write(hexParams);
      } else {
        return defaultColor; // Fallback
      }
      
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (e) {
      return defaultColor; // Fallback
    }
  }
}
