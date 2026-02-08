import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../services/data_service.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../login_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'employee_profile_screen.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../providers/notification_provider.dart';
import '../notifications_screen.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  final DataService _dataService = DataService();
  List<Appointment> _appointments = [];
  bool _isLoading = true;

  // Filter & Sort State
  String? _selectedStatus; // null = All
  bool _sortAscending = false;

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

  List<Appointment> get _filteredAppointments {
    List<Appointment> filtered = List.from(_appointments);

    // Filter
    if (_selectedStatus != null) {
      filtered = filtered.where((a) => a.status.toLowerCase() == _selectedStatus!.toLowerCase()).toList();
    }

    // Sort
    filtered.sort((a, b) {
      return _sortAscending 
          ? a.formattedDate.compareTo(b.formattedDate) 
          : b.formattedDate.compareTo(a.formattedDate);
    });

    return filtered;
  }

  // ... _startTask and _markAsCompleted methods remain the same ...
  Future<void> _startTask(int id) async {
    setState(() => _isLoading = true);
    try {
      // Get current location
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Los servicios de ubicación están desactivados.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Permisos de ubicación denegados';
      }

      Position position = await Geolocator.getCurrentPosition();

      await _dataService.updateAppointment(
        id, 
        status: 'in_progress',
        employeeLatitude: position.latitude.toString(),
        employeeLongitude: position.longitude.toString(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Tarea Iniciada! Ubicación Enviada.')));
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Tarea Completada!')));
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
    final displayedAppointments = _filteredAppointments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Órdenes de Trabajo'),
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, np, _) => Badge(
              label: Text(np.unreadCount.toString()),
              isLabelVisible: np.unreadCount > 0,
              offset: const Offset(-4, 4),
              child: IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                },
                tooltip: 'Notificaciones',
              ),
            ),
          ),
          IconButton(
            icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
            tooltip: _sortAscending ? 'Más antiguos primero' : 'Más recientes primero',
            onPressed: () {
              setState(() => _sortAscending = !_sortAscending);
            },
          ),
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
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(auth.user?.name ?? 'Empleado'),
              accountEmail: Text(auth.user?.email ?? ''),
              currentAccountPicture: auth.user?.profilePhotoUrl != null
                ? CircleAvatar(backgroundImage: NetworkImage(auth.user!.profilePhotoUrl!))
                : const CircleAvatar(child: Icon(Icons.person)),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Mi Perfil'),
              onTap: () {
                 Navigator.pop(context); // Close drawer
                 Navigator.push(
                   context, 
                   MaterialPageRoute(builder: (_) => const EmployeeProfileScreen())
                 );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar Sesión'),
              onTap: () {
                auth.logout();
              },
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
            child: Row(
              children: [
                _buildFilterChip('Todas', null),
                const SizedBox(width: 8),
                _buildFilterChip('Pendientes', 'confirmed'), // Employees see 'confirmed' as their 'pending' TODO
                const SizedBox(width: 8),
                _buildFilterChip('En Progreso', 'in_progress'),
                const SizedBox(width: 8),
                _buildFilterChip('Completadas', 'completed'),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : displayedAppointments.isEmpty 
                  ? const Center(child: Text("No hay tareas asignadas aún."))
                  : ListView.builder(
                      itemCount: displayedAppointments.length,
                      itemBuilder: (context, index) {
                        final appt = displayedAppointments[index];
                        return Card(
                          margin: const EdgeInsets.all(8.0),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(appt.service.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                const SizedBox(height: 8),
                                Text('Ubicación: ${appt.location}'),
                                Text('Fecha: ${appt.formattedDate}'),
                                Text('Cliente: ${appt.user?.name ?? "Desconocido"}'),
                                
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
                                      label: const Text('Iniciar Tarea', style: TextStyle(color: Colors.white)),
                                      onPressed: () => _startTask(appt.id),
                                    ),
                                  )
                                else if (appt.status == 'in_progress')
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                      icon: const Icon(Icons.check, color: Colors.white),
                                      label: const Text('Finalizar Tarea', style: TextStyle(color: Colors.white)),
                                      onPressed: () => _markAsCompleted(appt.id),
                                    ),
                                  )
                                else
                                  Text('Estado: ${_getStatusLabel(appt.status)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'PENDIENTE';
      case 'confirmed':
        return 'CONFIRMADA';
      case 'in_progress':
        return 'EN PROGRESO';
      case 'completed':
        return 'COMPLETADA';
      case 'cancelled':
        return 'CANCELADA';
      default:
        return status.toUpperCase();
    }
  }

  Widget _buildFilterChip(String label, String? statusValue) {
    final bool isSelected = _selectedStatus == statusValue;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedStatus = selected ? statusValue : null;
        });
      },
      backgroundColor: Colors.grey[200],
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      labelStyle: TextStyle(
        color: isSelected ? Theme.of(context).primaryColor : Colors.black,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
