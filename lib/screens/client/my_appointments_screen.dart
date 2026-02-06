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
  late Future<List<Appointment>> _appointmentsFuture;

  @override
  void initState() {
    super.initState();
    _appointmentsFuture = _dataService.getMyAppointments();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Appointments')),
      body: FutureBuilder<List<Appointment>>(
        future: _appointmentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No appointments found.'));
          }

          final appointments = snapshot.data!;
          return ListView.builder(
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final appt = appointments[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getStatusColor(appt.status),
                    child: Icon(
                      Icons.event,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(appt.service?.name ?? 'Unknown Service'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appt.formattedDate),
                      Text(appt.location),
                      Text('Status: ${appt.status}',
                          style: TextStyle(
                            color: _getStatusColor(appt.status),
                            fontWeight: FontWeight.bold,
                          )),
                      if (appt.status == 'completed' && appt.rating == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.star, size: 16),
                            label: const Text('Rate Service'),
                            onPressed: () => _showRatingDialog(context, appt.id),
                          ),
                        ),
                      if (appt.rating != null)
                         Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            children: List.generate(5, (index) => Icon(
                              index < appt.rating! ? Icons.star : Icons.star_border,
                              color: Colors.amber,
                              size: 16,
                            )),
                          ),
                        )
                    ],
                  ),
                ),
              );
            },
          );
        },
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
              title: const Text('Rate Service'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('How was your experience?'),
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
                    decoration: const InputDecoration(labelText: 'Comments (Optional)'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      await _dataService.rateAppointment(appointmentId, _rating, _commentController.text);
                      // Use 'this.setState' or just 'setState' now that it's not shadowed
                      setState(() {
                        // Refresh the list to remove the button and show stars
                         _appointmentsFuture = _dataService.getMyAppointments();
                      });
                      if(mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you for your rating!')));
                      }
                    } catch (e) {
                      if(mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  child: const Text('Submit'),
                ),
              ],
            );
          }
        );
      },
    );
  }
}
