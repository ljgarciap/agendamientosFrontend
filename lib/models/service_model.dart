class Service {
  final int id;
  final String name;
  final String detail;
  final String? icon;
  final String category;

  Service({
    required this.id,
    required this.name,
    required this.detail,
    this.icon,
    required this.category,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id'],
      name: json['name'],
      detail: json['detail'],
      icon: json['icon'],
      category: json['category'],
    );
  }
}
