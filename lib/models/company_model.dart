class Company {
  final int id;
  final String name;
  final String? logoUrl;
  final String? primaryColorHex;
  final String? secondaryColorHex;
  final String? backgroundColorHex;
  final String? aboutUs;
  final String? address;
  final double? latitude;
  final double? longitude;

  Company({
    required this.id,
    required this.name,
    this.logoUrl,
    this.primaryColorHex,
    this.secondaryColorHex,
    this.backgroundColorHex,
    this.aboutUs,
    this.address,
    this.latitude,
    this.longitude,
  });

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'],
      name: json['name'],
      logoUrl: json['logo_url'],
      primaryColorHex: json['primary_color_hex'],
      secondaryColorHex: json['secondary_color_hex'],
      backgroundColorHex: json['background_color_hex'],
      aboutUs: json['about_us'],
      address: json['address'],
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logo_url': logoUrl,
      'primary_color_hex': primaryColorHex,
      'secondary_color_hex': secondaryColorHex,
      'background_color_hex': backgroundColorHex,
      'about_us': aboutUs,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
