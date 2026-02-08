import 'api_service.dart';
import '../models/service_model.dart';
import '../models/appointment_model.dart';
import '../models/user_model.dart';

class DataService {
  final ApiService _api = ApiService();

  Future<List<Service>> getServices() async {
    final response = await _api.get('services');
    if (response is List) {
       return response.map((json) => Service.fromJson(json)).toList();
    }
    final List<dynamic> data = response['data'];
    return data.map((json) => Service.fromJson(json)).toList();
  }

  Future<List<Appointment>> getMyAppointments() async {
    final response = await _api.get('appointments');
    if (response is List) {
       return response.map((json) => Appointment.fromJson(json)).toList();
    }
    final List<dynamic> data = response['data'] ?? [];
    return data.map((json) => Appointment.fromJson(json)).toList();
  }

  Future<Appointment> createAppointment({
    required int serviceId,
    required DateTime date,
    required String location,
    String? latitude,
    String? longitude,
  }) async {
    final response = await _api.post('appointments', {
      'service_id': serviceId,
      'scheduled_at': date.toIso8601String(), // Send ISO format
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
    });
    
    // Backend might return the object directly or wrapped
    final data = (response is Map && response.containsKey('data')) 
        ? response['data'] 
        : response;
        
    return Appointment.fromJson(data);
  }

  Future<List<User>> getEmployees() async {
    final response = await _api.get('users?role=user');
    // Backend returns {data: [...]} 
    // Need to handle both List and Map response for robustness, though we standardized on Map.
    final data = (response is Map && response.containsKey('data')) 
        ? response['data'] 
        : response;

    if (data is List) {
       return data.map((json) => User.fromJson(json)).toList();
    }
    return [];
  }

  // Admin: Get all appointments
  Future<List<Appointment>> getAllAppointments() async {
    final response = await _api.get('appointments');
    final data = (response is Map && response.containsKey('data')) 
        ? response['data'] 
        : response;
    
    if (data is List) {
      return data.map((json) => Appointment.fromJson(json)).toList();
    }
    return [];
  }

  // Update status or assign employee
  // Update status or assign employee (and now tracking)
  Future<Appointment> updateAppointment(int id, {
    String? status, 
    int? assignedTo,
    String? employeeLatitude,
    String? employeeLongitude,
  }) async {
    final body = <String, dynamic>{};
    if (status != null) body['status'] = status;
    if (assignedTo != null) body['assigned_to'] = assignedTo;
    if (employeeLatitude != null) body['employee_latitude'] = employeeLatitude;
    if (employeeLongitude != null) body['employee_longitude'] = employeeLongitude;

    final response = await _api.put('appointments/$id', body);
    
    final data = (response is Map && response.containsKey('data')) 
        ? response['data'] 
        : response;
        
    return Appointment.fromJson(data);
  }

  Future<Appointment> rateAppointment(int id, int rating, String? comment) async {
    final body = {
      'rating': rating,
      'review_comment': comment,
    };
    final response = await _api.post('appointments/$id/rate', body);
    
    final data = (response is Map && response.containsKey('data')) 
        ? response['data'] 
        : response;
        
    return Appointment.fromJson(data);
  }
  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await _api.get('dashboard/stats');
    return response is Map<String, dynamic> ? response : {};
  }

  Future<List<User>> getCompanyClients() async {
    final response = await _api.get('company/clients');
    if (response is List) {
       return response.map((json) => User.fromJson(json)).toList();
    }
    return [];
  }
}
