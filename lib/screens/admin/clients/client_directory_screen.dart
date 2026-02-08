import 'package:flutter/material.dart';
import '../../../../services/data_service.dart';
import '../../../../models/user_model.dart';
import 'package:intl/intl.dart';

class ClientDirectoryScreen extends StatefulWidget {
  const ClientDirectoryScreen({super.key});

  @override
  State<ClientDirectoryScreen> createState() => _ClientDirectoryScreenState();
}

class _ClientDirectoryScreenState extends State<ClientDirectoryScreen> {
  final DataService _dataService = DataService();
  List<User> _clients = [];
  List<User> _filteredClients = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchClients();
  }

  Future<void> _fetchClients() async {
    try {
      final clients = await _dataService.getCompanyClients();
      if (mounted) {
        setState(() {
          _clients = clients;
          _filteredClients = clients;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando clientes: $e')));
      }
    }
  }

  void _filterClients(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredClients = _clients;
      } else {
        _filteredClients = _clients.where((c) {
          final name = c.name.toLowerCase();
          final email = c.email.toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || email.contains(q);
        }).toList();
      }
    });
  }

  void _showClientDetails(User client) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage: client.profilePhotoUrl != null ? NetworkImage(client.profilePhotoUrl!) : null,
                  child: client.profilePhotoUrl == null ? Text(client.name[0], style: const TextStyle(fontSize: 40)) : null,
                ),
              ),
              const SizedBox(height: 16),
              Center(child: Text(client.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
              Center(child: Text(client.email, style: const TextStyle(fontSize: 16, color: Colors.grey))),
              
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              
              _detailRow(Icons.phone, 'Teléfono', client.phone ?? 'No registrado'),
              _detailRow(Icons.cake, 'Cumpleaños', client.birthDate != null ? DateFormat('dd/MM/yyyy').format(client.birthDate!) : 'No registrado'),
              _detailRow(Icons.history, 'Última Cita', client.lastAppointment != null ? DateFormat('dd/MM/yyyy HH:mm').format(client.lastAppointment!) : 'N/A'),
              _detailRow(Icons.repeat, 'Total Citas', '${client.appointmentsCount ?? 0}'),
              
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blueGrey, size: 20),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Buscar cliente...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: _filterClients,
          ),
        ),
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : _filteredClients.isEmpty
                ? const Center(child: Text('No se encontraron clientes.'))
                : ListView.builder(
                    itemCount: _filteredClients.length,
                    itemBuilder: (context, index) {
                      final client = _filteredClients[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: client.profilePhotoUrl != null ? NetworkImage(client.profilePhotoUrl!) : null,
                          child: client.profilePhotoUrl == null ? Text(client.name[0]) : null,
                        ),
                        title: Text(client.name),
                        subtitle: Text(client.email),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showClientDetails(client),
                      );
                    },
                  ),
        ),
      ],
    );
  }
}
