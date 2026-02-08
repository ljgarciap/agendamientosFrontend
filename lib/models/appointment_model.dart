import 'user_model.dart';
import 'service_model.dart';
import 'package:intl/intl.dart';

class Appointment {
  final int id;
  final DateTime date;
  final String status;
  final String location;
  final String? latitude;
  final String? longitude;
  final Service service;
  final User? user; // Client
  final User? assignedUser; // Employee
  final String? employeeLatitude;
  final String? employeeLongitude;
  final int? rating;
  final String? reviewComment;

  Appointment({
    required this.id,
    required this.date,
    required this.status,
    required this.location,
    this.latitude,
    this.longitude,
    required this.service,
    this.user,
    this.assignedUser,
    this.employeeLatitude,
    this.employeeLongitude,
    this.rating,
    this.reviewComment,
  });

  Appointment copyWith({
    int? id,
    DateTime? date,
    String? status,
    String? location,
    String? latitude,
    String? longitude,
    Service? service,
    User? user,
    User? assignedUser,
    String? employeeLatitude,
    String? employeeLongitude,
    int? rating,
    String? reviewComment,
  }) {
    return Appointment(
      id: id ?? this.id,
      date: date ?? this.date,
      status: status ?? this.status,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      service: service ?? this.service,
      user: user ?? this.user,
      assignedUser: assignedUser ?? this.assignedUser,
      employeeLatitude: employeeLatitude ?? this.employeeLatitude,
      employeeLongitude: employeeLongitude ?? this.employeeLongitude,
      rating: rating ?? this.rating,
      reviewComment: reviewComment ?? this.reviewComment,
    );
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'],
      date: DateTime.parse(json['scheduled_at']),
      status: json['status'],
      location: json['location'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      service: json['service'] != null 
          ? Service.fromJson(json['service']) 
          : Service(id: 0, name: 'Unknown Service', detail: 'N/A', category: 'N/A', icon: ''),
      user: json['user'] != null ? User.fromJson(json['user']) : null,
      assignedUser: json['assigned_user'] != null ? User.fromJson(json['assigned_user']) : null,
      employeeLatitude: json['employee_latitude']?.toString(),
      employeeLongitude: json['employee_longitude']?.toString(),
      rating: json['rating'] is String 
          ? int.tryParse(json['rating']) 
          : json['rating'],
      reviewComment: json['review_comment'],
    );
  }

  String get formattedDate {
    return DateFormat('MMM d, yyyy h:mm a').format(date);
  }
}
