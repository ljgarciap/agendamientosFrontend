import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // TODO: Change this URL to your actual backend URL
  // For Android Emulator use 10.0.2.2 instead of localhost
  static const String baseUrl = 'http://localhost:8000/api';

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String endpoint) async {
    // Add timestamp to prevent browser caching on Web
    final separator = endpoint.contains('?') ? '&' : '?';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final url = Uri.parse('$baseUrl/$endpoint${separator}_t=$timestamp'); // Fixed syntax
    
    final headers = await _getHeaders();
    final response = await http.get(url, headers: headers);
    return _handleResponse(response);
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl/$endpoint');
    final headers = await _getHeaders();
    final response = await http.post(
      url,
      headers: headers,
      body: jsonEncode(data),
    );
    return _handleResponse(response);
  }

  Future<dynamic> put(String endpoint, Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl/$endpoint');
    final headers = await _getHeaders();
    final response = await http.put(
      url,
      headers: headers,
      body: jsonEncode(data),
    );
    return _handleResponse(response);
  }

  Future<dynamic> delete(String endpoint) async {
    final url = Uri.parse('$baseUrl/$endpoint');
    final headers = await _getHeaders();
    final response = await http.delete(url, headers: headers);
    return _handleResponse(response);
  }

  Future<dynamic> postMultipart(String endpoint, Map<String, String> fields, {List<int>? fileBytes, String? filename, String? fileField}) async {
    final url = Uri.parse('$baseUrl/$endpoint');
    final headers = await _getHeaders();
    headers.remove('Content-Type');

    var request = http.MultipartRequest('POST', url);
    request.headers.addAll(headers);
    request.fields.addAll(fields);

    if (fileBytes != null && fileField != null && filename != null) {
      request.files.add(http.MultipartFile.fromBytes(
        fileField,
        fileBytes,
        filename: filename,
      ));
    }

    final streamlinedResponse = await request.send();
    final response = await http.Response.fromStream(streamlinedResponse);
    return _handleResponse(response);
  }

  // Helper for PUT multipart (Laravel method spoofing)
  Future<dynamic> postMultipartMethodPut(String endpoint, Map<String, String> fields, {List<int>? fileBytes, String? filename, String? fileField}) async {
    fields['_method'] = 'PUT'; // Spoof PUT
    return postMultipart(endpoint, fields, fileBytes: fileBytes, filename: filename, fileField: fileField);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error ${response.statusCode}: ${response.body}');
    }
  }
}
