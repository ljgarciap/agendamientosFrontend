import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../services/data_service.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../login_screen.dart';
import 'package:geolocator/geolocator.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  final DataService _dataService = DataService();
  List<Appointment> _appointments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAppointments();
  }

  double? _calculateAverageRating(List<Appointment> appointments) {
    final rated = appointments.where((a) => a.rating != null).toList();
    if (rated.isEmpty) return null;
    final sum = rated.fold(0, (previousValue, element) => previousValue + element.rating!);
    return sum / rated.length;
  }
  
  double? _currentAverageRating;

  Future<void> _fetchAppointments() async {
    setState(() => _isLoading = true);
    try {
      // getMyAppointments fetches appointments assigned to 'this' user if role is 'user'
      final data = await _dataService.getMyAppointments();
      setState(() {
        _appointments = data;
        _currentAverageRating = _calculateAverageRating(data);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _startTask(int id) async {
    setState(() => _isLoading = true);
    try {
      // Get current location
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location services are disabled.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Location permissions are denied';
      }

      Position position = await Geolocator.getCurrentPosition();

      await _dataService.updateAppointment(
        id, 
        status: 'in_progress',
        employeeLatitude: position.latitude.toString(),
        employeeLongitude: position.longitude.toString(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task Started! Location Sent.')));
        _fetchAppointments();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsCompleted(int id) async {
    setState(() => _isLoading = true);
    try {
      await _dataService.updateAppointment(id, status: 'completed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task Completed!')));
        _fetchAppointments();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Work Orders'),
        actions: [
          // Show Rating
          if (_currentAverageRating != null)
            Padding(
               padding: const EdgeInsets.only(right: 16),
               child: Center(child: Text('⭐ ${_currentAverageRating!.toStringAsFixed(1)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              auth.logout();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _appointments.isEmpty 
              ? const Center(child: Text("No assigned tasks yet."))
              : ListView.builder(
                  itemCount: _appointments.length,
                  itemBuilder: (context, index) {
                    final appt = _appointments[index];
                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(appt.service.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            const SizedBox(height: 8),
                            Text('Location: ${appt.location}'),
                            Text('Date: ${appt.formattedDate}'),
                            Text('Client: ${appt.user?.name ?? "Unknown"}'),
                            
                            if (appt.latitude != null && appt.longitude != null)
                              Container(
                                height: 150,
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: FlutterMap(
                                    options: MapOptions(
                                      initialCenter: LatLng(double.parse(appt.latitude!), double.parse(appt.longitude!)),
                                      initialZoom: 15.0,
                                    ),
                                    children: [
                                      TileLayer(
                                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                        userAgentPackageName: 'com.example.agendamientos',
                                      ),
                                      MarkerLayer(
                                        markers: [
                                          Marker(
                                            point: LatLng(double.parse(appt.latitude!), double.parse(appt.longitude!)),
                                            width: 40,
                                            height: 40,
                                            child: const Icon(Icons.location_on, color: Colors.blue, size: 40),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 16),
                            if (appt.status == 'confirmed')
                                SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                                  icon: const Icon(Icons.play_arrow, color: Colors.white),
                                  label: const Text('Start Task', style: TextStyle(color: Colors.white)),
                                  onPressed: () => _startTask(appt.id),
                                ),
                              )
                            else if (appt.status == 'in_progress')
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                  icon: const Icon(Icons.check, color: Colors.white),
                                  label: const Text('Finish Task', style: TextStyle(color: Colors.white)),
                                  onPressed: () => _markAsCompleted(appt.id),
                                ),
                              )
                            else
                              Text('Status: ${appt.status.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
