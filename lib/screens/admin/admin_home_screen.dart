import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../services/data_service.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../login_screen.dart';
import 'appointment_detail_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final DataService _dataService = DataService();
  List<Appointment> _appointments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAppointments();
  }

  Future<void> _fetchAppointments() async {
    setState(() => _isLoading = true);
    try {
      final data = await _dataService.getAllAppointments();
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

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green;
      case 'completed': return Colors.blue;
      case 'cancelled': return Colors.red;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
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
          : ListView.builder(
              itemCount: _appointments.length,
              itemBuilder: (context, index) {
                final appt = _appointments[index];
                return Card(
                  margin: const EdgeInsets.all(8.0),
                  child: ListTile(
                    title: Text(appt.service.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Client: ${appt.user?.name ?? "Unknown"}'),
                        Text(appt.formattedDate),
                        Text('Assigned to: ${appt.assignedUser?.name ?? "Unassigned"}'),
                      ],
                    ),
                    trailing: Chip(
                      label: Text(appt.status.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10)),
                      backgroundColor: _getStatusColor(appt.status),
                    ),
                    onTap: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AppointmentDetailScreen(appointment: appt),
                        ),
                      );
                      if (result == true) {
                        _fetchAppointments(); // Refresh if changed
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}
