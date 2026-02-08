import 'package:flutter/material.dart';
import '../../services/data_service.dart';
import '../../models/appointment_model.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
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

  Future<void> _fetchAppointments() async {
    setState(() => _isLoading = true);
    try {
      final data = await _dataService.getMyAppointments();
      setState(() {
        _appointments = data;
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

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'completed':
        return Colors.blue; 
      default:
        return Colors.orange; // pending
    }
  }

  String _translateStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return 'Pendiente';
      case 'confirmed': return 'Confirmada';
      case 'cancelled': return 'Cancelada';
      case 'completed': return 'Completada';
      case 'in_progress': return 'En Progreso';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedAppointments = _filteredAppointments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Citas'),
        actions: [
          IconButton(
            icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
            tooltip: _sortAscending ? 'Más antiguos primero' : 'Más recientes primero',
            onPressed: () {
              setState(() => _sortAscending = !_sortAscending);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchAppointments,
        child: Column(
          children: [
             // Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: Row(
                children: [
                  _buildFilterChip('Todas', null),
                  const SizedBox(width: 8),
                  _buildFilterChip('Pendientes', 'pending'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Confirmadas', 'confirmed'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Completadas', 'completed'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Canceladas', 'cancelled'),
                ],
              ),
            ),
            const Divider(height: 1),
  
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : displayedAppointments.isEmpty
                      ? Center(child: ListView(children: const [SizedBox(height: 100), Center(child: Text('No se encontraron citas.'))]))
                      : ListView.builder(
                          itemCount: displayedAppointments.length,
                          physics: const AlwaysScrollableScrollPhysics(), // Important for RefreshIndicator
                          itemBuilder: (context, index) {
                          final appt = displayedAppointments[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: _getStatusColor(appt.status),
                                        child: const Icon(Icons.event, color: Colors.white),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              appt.service.name,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(appt.formattedDate),
                                            Text(appt.location),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Estado: ${_translateStatus(appt.status)}',
                                              style: TextStyle(
                                                color: _getStatusColor(appt.status),
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  // Employee Section
                                  if (appt.assignedUser != null) ...[
                                    const SizedBox(height: 12),
                                    const Divider(),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundImage: appt.assignedUser!.profilePhotoUrl != null
                                              ? NetworkImage(appt.assignedUser!.profilePhotoUrl!)
                                              : null,
                                          child: appt.assignedUser!.profilePhotoUrl == null
                                              ? const Icon(Icons.person, size: 14)
                                              : null,
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Atendido por: ${appt.assignedUser!.name}', 
                                                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                            if (appt.assignedUser!.averageRating != null)
                                              Row(
                                                children: List.generate(5, (index) => Icon(
                                                  index < (appt.assignedUser!.averageRating! + 0.5).floor() ? Icons.star : Icons.star_border,
                                                  color: Colors.amber,
                                                  size: 12,
                                                )),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Actions: Rate or Cancel
                                  if (appt.status == 'completed' && appt.rating == null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 12.0),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          icon: const Icon(Icons.star, size: 16),
                                          label: const Text('Calificar Servicio'),
                                          onPressed: () => _showRatingDialog(context, appt.id),
                                        ),
                                      ),
                                    ),
                                  
                                  if (appt.rating != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 12.0),
                                      child: Row(
                                        children: [
                                          const Text('Tu Calificación: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                          ...List.generate(5, (index) => Icon(
                                            index < appt.rating! ? Icons.star : Icons.star_border,
                                            color: Colors.amber,
                                            size: 16,
                                          )),
                                        ],
                                      ),
                                    ),

                                  if ((appt.status == 'pending' || appt.status == 'confirmed') && 
                                       DateTime.now().add(const Duration(hours: 1)).isBefore(appt.date))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton.icon(
                                          icon: const Icon(Icons.cancel, color: Colors.red, size: 16),
                                          label: const Text('Cancelar Cita', style: TextStyle(color: Colors.red)),
                                          onPressed: () => _confirmCancellation(context, appt),
                                        ),
                                      ),
                                    ),

                                ],
                              ),
                            ),
                          );
                        },
                        ),
            ),
          ],
        ),
      ),
    );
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

  Future<void> _showRatingDialog(BuildContext context, int appointmentId) async {
    int _rating = 5;
    final TextEditingController _commentController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Calificar Servicio'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('¿Cómo fue tu experiencia?'),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 30,
                        ),
                        onPressed: () {
                          setDialogState(() => _rating = index + 1);
                        },
                      );
                    }),
                  ),
                  TextField(
                    controller: _commentController,
                    decoration: const InputDecoration(labelText: 'Comentarios (Opcional)'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      await _dataService.rateAppointment(appointmentId, _rating, _commentController.text);
                      // Update local state for immediate feedback
                      if (mounted) {
                        setState(() {
                          final idx = _appointments.indexWhere((a) => a.id == appointmentId);
                          if (idx != -1) {
                            _appointments[idx] = _appointments[idx].copyWith(rating: _rating);
                          }
                        });
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Gracias por su calificación!')));
                        await _fetchAppointments(); // Refresh from server to be sure
                      }
                    } catch (e) {
                      if(mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  child: const Text('Enviar'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _confirmCancellation(BuildContext context, Appointment appt) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Cancelación'),
        content: const Text('¿Estás seguro de que deseas cancelar esta cita? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, Cancelar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      setState(() => _isLoading = true);
      try {
        await _dataService.updateAppointment(appt.id, status: 'cancelled');
        if (mounted) {
           // Update local state immediately
           setState(() {
             final idx = _appointments.indexWhere((a) => a.id == appt.id);
             if (idx != -1) {
               _appointments[idx] = _appointments[idx].copyWith(status: 'cancelled');
             }
           });
           
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Cita cancelada correctamente.'))
           );
           
           await _fetchAppointments(); // Refresh from server
        }
      } catch (e) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text('No se pudo cancelar: $e'))
           );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }
}
