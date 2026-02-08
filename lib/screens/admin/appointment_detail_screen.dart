import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../models/user_model.dart';
import '../../services/data_service.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final Appointment appointment;

  const AppointmentDetailScreen({super.key, required this.appointment});

  @override
  State<AppointmentDetailScreen> createState() => _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  final DataService _dataService = DataService();
  List<User> _employees = [];
  User? _selectedEmployee;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      final employees = await _dataService.getEmployees();
      setState(() {
        _employees = employees;
        // Pre-select if already assigned
        if (widget.appointment.assignedUser != null) {
          try {
             _selectedEmployee = employees.firstWhere((e) => e.id == widget.appointment.assignedUser!.id);
          } catch (_) {
            // Employee might not be in the list anymore
          }
        }
      });
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando empleados: $e')));
      }
    }
  }

  Future<void> _approveAndAssign() async {
    if (_selectedEmployee == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleccione un empleado primero')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _dataService.updateAppointment(
        widget.appointment.id,
        status: 'confirmed',
        assignedTo: _selectedEmployee!.id,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Asignado exitosamente!')));
        Navigator.pop(context, true); // Return true to refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancel() async {
    setState(() => _isLoading = true);
    try {
      await _dataService.updateAppointment(
        widget.appointment.id,
        status: 'cancelled',
      );
      if (mounted) {
        Navigator.pop(context, true);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Detalles de la Cita')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Servicio: ${widget.appointment.service.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Cliente: ${widget.appointment.user?.name ?? "Desconocido"}'),
            const SizedBox(height: 5),
            Text('Fecha: ${widget.appointment.formattedDate}'),
            const SizedBox(height: 5),
            Text('Ubicación: ${widget.appointment.location}'),
            
            // Map View
            if (widget.appointment.latitude != null && widget.appointment.longitude != null)
              Container(
                height: 200,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        double.parse(widget.appointment.latitude!), 
                        double.parse(widget.appointment.longitude!)
                      ),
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
                            point: LatLng(
                              double.parse(widget.appointment.latitude!), 
                              double.parse(widget.appointment.longitude!)
                            ),
                            width: 60,
                            height: 60,
                            child: const Icon(Icons.location_on, color: Colors.blue, size: 40),
                          ),
                          // Employee Location Marker (if available)
                          if (widget.appointment.employeeLatitude != null && widget.appointment.employeeLongitude != null)
                             Marker(
                              point: LatLng(
                                double.parse(widget.appointment.employeeLatitude!), 
                                double.parse(widget.appointment.employeeLongitude!)
                              ),
                              width: 60,
                              height: 60,
                              child: const Column(
                                children: [
                                  Icon(Icons.directions_car, color: Colors.green, size: 30),
                                  Text("Técnico", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 5),
            Text('Estado Actual: ${_translateStatus(widget.appointment.status)}'),
            
            // Show Rating if available
            if (widget.appointment.rating != null) ...[
              const SizedBox(height: 10),
              const Divider(),
              const Text('Calificación del Cliente:', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: List.generate(5, (index) => Icon(
                  index < widget.appointment.rating! ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                )),
              ),
              if (widget.appointment.reviewComment != null)
                Text('Comentario: "${widget.appointment.reviewComment}"', style: const TextStyle(fontStyle: FontStyle.italic)),
              const Divider(),
            ],

            if (widget.appointment.status == 'pending' || widget.appointment.status == 'confirmed') ...[
               const SizedBox(height: 30),
               
               const Text('Asignar Empleado:', style: TextStyle(fontWeight: FontWeight.bold)),
               DropdownButton<User>(
                 isExpanded: true,
                 value: _selectedEmployee,
                 hint: const Text('Seleccionar Empleado'),
                 items: _employees.map((e) => DropdownMenuItem(value: e, child: Text(e.name))).toList(),
                 onChanged: (User? val) {
                   setState(() => _selectedEmployee = val);
                 },
               ),
            ],

            const Spacer(),
            
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (widget.appointment.status == 'pending' || widget.appointment.status == 'confirmed')
              Row(
                children: [
                   Expanded(
                     child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: _cancel,
                        child: const Text('Cancelar Cita', style: TextStyle(color: Colors.white)),
                     ),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        onPressed: _approveAndAssign,
                        child: const Text('Aprobar y Asignar', style: TextStyle(color: Colors.white)),
                     ),
                   ),
                ],
              )
            else
               // If In Progress or Completed, show status message instead of actions
               Center(
                 child: Text(
                   widget.appointment.status == 'cancelled' 
                     ? 'Cita Cancelada' 
                     : 'El servicio está ${_translateStatus(widget.appointment.status)}. Acciones deshabilitadas.',
                   style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
                 ),
               ),
          ],
        ),
      ),
    );
  }
  String _translateStatus(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return 'Confirmada';
      case 'completed': return 'Completada';
      case 'cancelled': return 'Cancelada';
      case 'pending': return 'Pendiente';
      case 'in_progress': return 'En Progreso';
      default: return status;
    }
  }
}
