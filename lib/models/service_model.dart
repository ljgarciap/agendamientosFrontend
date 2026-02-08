class Service {
  final int id;
  final String name;
  final String detail;
  final String? icon;
  final String category;
  final String? locationType; // 'onsite', 'delivery', 'both'
  final String? imageUrl;
  final double? price; // Added price
  final int? durationMinutes; // Added duration

  Service({
    required this.id,
    required this.name,
    required this.detail,
    this.icon,
    required this.category,
    this.locationType,
    this.imageUrl,
    this.price,
    this.durationMinutes,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id'],
      name: json['name'],
      detail: json['detail'],
      icon: json['icon'],
      category: json['category'],
      locationType: json['location_type'],
      imageUrl: json['image_url'],
      price: json['price'] != null ? double.tryParse(json['price'].toString()) : null,
      durationMinutes: json['duration_minutes'] != null ? int.tryParse(json['duration_minutes'].toString()) : null,
    );
  }
}
