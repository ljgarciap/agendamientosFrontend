class User {
  final int id;
  final String name;
  final String email;
  final String role; // 'admin', 'user', 'client'
  final double? averageRating;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.averageRating,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    print('Parsing User JSON: $json');
    String detectedRole = 'client';
    
    if (json['role'] != null) {
      detectedRole = json['role'];
    } else if (json['roles'] != null && json['roles'] is List && (json['roles'] as List).isNotEmpty) {
      final firstRole = json['roles'][0];
      if (firstRole is String) {
        detectedRole = firstRole;
      } else if (firstRole is Map && firstRole['name'] != null) {
        detectedRole = firstRole['name'];
      }
    }
    
    print('Detected Role: $detectedRole');

    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: detectedRole,
      averageRating: json['average_rating'] != null 
          ? double.tryParse(json['average_rating'].toString()) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'average_rating': averageRating,
    };
  }
}
