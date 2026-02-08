class User {
  final int id;
  final String name;
  final String email;
  final String role; // 'admin', 'user', 'client'
  final double? averageRating;
  final String? profilePhotoUrl;
  final int? companyId;
  final DateTime? birthDate;
  final String? phone;
  final int? appointmentsCount; // For Client Directory
  final DateTime? lastAppointment; // For Client Directory

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.roles = const [], // Default empty
    this.averageRating,
    this.profilePhotoUrl,
    this.companyId,
    this.birthDate,
    this.phone,
    this.appointmentsCount,
    this.lastAppointment,
  });

  final List<String> roles; // Store all assigned roles

  factory User.fromJson(Map<String, dynamic> json) {
    print('Parsing User JSON: $json');
    List<String> parsedRoles = [];
    String detectedRole = 'client';
    
    // Parse all roles
    if (json['roles'] != null && json['roles'] is List) {
      for (var r in json['roles']) {
        if (r is String) {
          parsedRoles.add(r.toLowerCase());
        } else if (r is Map && r['name'] != null) {
          parsedRoles.add(r['name'].toString().toLowerCase());
        }
      }
    }
    
    // Determine primary role (preserve existing logic or use first available)
    if (json['role'] != null) {
      detectedRole = json['role'];
    } else if (parsedRoles.isNotEmpty) {
      detectedRole = parsedRoles.first;
    }
    
    print('Detected Role: $detectedRole, All Roles: $parsedRoles');

    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: detectedRole,
      roles: parsedRoles,
      averageRating: json['average_rating'] != null 
          ? double.tryParse(json['average_rating'].toString()) 
          : null,
      profilePhotoUrl: json['profile_photo_url'],
      companyId: json['company_id'], // Parsing company_id
      birthDate: json['birth_date'] != null ? DateTime.parse(json['birth_date']) : null,
      phone: json['phone'],
      appointmentsCount: json['appointments_count'],
      lastAppointment: json['last_appointment'] != null ? DateTime.parse(json['last_appointment']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'roles': roles,
      'average_rating': averageRating,
      'profile_photo_url': profilePhotoUrl,
      'company_id': companyId,
      'birth_date': birthDate?.toIso8601String(),
      'phone': phone,
    };
  }
}
