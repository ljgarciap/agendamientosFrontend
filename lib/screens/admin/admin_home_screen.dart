import 'package:flutter/material.dart';
import '../../models/appointment_model.dart';
import '../../services/data_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/config_provider.dart'; // Added Import
import 'package:provider/provider.dart';
import '../login_screen.dart';
import 'appointment_detail_screen.dart';
import 'service_list_screen.dart';
import 'employee_list_screen.dart';
import 'dashboard/admin_dashboard_widget.dart';
import 'clients/client_directory_screen.dart';
import 'company_profile_screen.dart';
import '../../providers/notification_provider.dart';
import '../notifications_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final DataService _dataService = DataService();
  List<Appointment> _appointments = [];
  bool _isLoading = true;

  // Search & Filter State
  int _selectedIndex = 0; // 0: Dashboard, 1: Appointments, 2: Clients
  String _searchQuery = '';
  String? _selectedStatus; // null = All
  bool _sortAscending = false; // Default Newest First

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

  List<Appointment> get _filteredAppointments {
    List<Appointment> filtered = List.from(_appointments);

    // 1. Filter by Status
    if (_selectedStatus != null) {
      filtered = filtered.where((a) => a.status.toLowerCase() == _selectedStatus!.toLowerCase()).toList();
    }

    // 2. Search by Client Name or Service Name
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        final clientName = a.user?.name.toLowerCase() ?? '';
        final serviceName = a.service.name.toLowerCase();
        return clientName.contains(query) || serviceName.contains(query);
      }).toList();
    }

    // 3. Sort by Date
    filtered.sort((a, b) {
      // Assuming date is parseable or comparing ids as proxy if date format is strictly YYYY-MM-DD string
      // Ideally we parse formattedDate, but let's use ID as proxy for "creation time" if date is just string
      // Or simply string compare if format is ISO. 
      // Let's try to parse if possible, or just string compare YYYY-MM-DD
      return _sortAscending 
          ? a.formattedDate.compareTo(b.formattedDate) 
          : b.formattedDate.compareTo(a.formattedDate);
    });

    return filtered;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green;
      case 'completed': return Colors.blue;
      case 'cancelled': return Colors.red;
      case 'in_progress': return Colors.purple; // Distinct color
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final config = Provider.of<ConfigProvider>(context); // Access Config
    final displayedAppointments = _filteredAppointments;
    
    return Scaffold(
      backgroundColor: config.backgroundColor,
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? 'Panel de Control' 
                 : _selectedIndex == 1 ? 'Gestión de Citas' 
                 : 'Directorio de Clientes'),
        backgroundColor: config.primaryColor,
        foregroundColor: Colors.white,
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
          // Sort button only for Appointments tab (index 1)
          if (_selectedIndex == 1)
            IconButton(
              icon: Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
              tooltip: _sortAscending ? 'Más antiguos primero' : 'Más recientes primero',
              onPressed: () {
                setState(() => _sortAscending = !_sortAscending);
              },
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Custom Drawer Header to avoid overlap
            DrawerHeader(
              decoration: BoxDecoration(
                color: config.primaryColor,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Logo Row
                   Row(
                     children: [
                       Container(
                         width: 60,
                         height: 60,
                         decoration: BoxDecoration(
                           color: config.secondaryColor, // Fallback background
                           shape: BoxShape.circle,
                           image: config.logoUrl.isNotEmpty 
                             ? DecorationImage(
                                 image: NetworkImage(config.logoUrl),
                                 fit: BoxFit.cover,
                               )
                             : null,
                         ),
                         child: config.logoUrl.isEmpty 
                           ? Center(
                               child: Text(
                                 config.companyName.isNotEmpty ? config.companyName[0].toUpperCase() : 'A',
                                 style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
                               ),
                             )
                           : null,
                       ),
                       const SizedBox(width: 16),
                       Expanded(
                         child: Text(
                           config.companyName, 
                           style: const TextStyle(
                             color: Colors.white,
                             fontWeight: FontWeight.bold, 
                             fontSize: 18,
                           ),
                           overflow: TextOverflow.ellipsis,
                           maxLines: 2,
                         ),
                       ),
                     ],
                   ),
                   const Spacer(),
                   // User Info
                   Text(
                     auth.user?.name ?? 'Admin', 
                     style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                   ),
                   Text(
                     auth.user?.email ?? '', 
                     style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13),
                   ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Inicio'),
              selected: _selectedIndex == 0,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 0);
              }, 
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Citas'),
              selected: _selectedIndex == 1,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Clientes'),
              selected: _selectedIndex == 2,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 2);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.work),
              title: const Text('Gestionar Servicios'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ServiceListScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Gestionar Empleados'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EmployeeListScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.business),
              title: const Text('Perfil de Empresa'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Cerrar Sesión'),
              onTap: () {
                Navigator.pop(context);
                auth.logout();
              },
            ),
          ],
        ),
      ),
      body: _selectedIndex == 0 
          ? const AdminDashboardWidget()
          : _selectedIndex == 1
              ? _buildAppointmentsTab(displayedAppointments) // Refactored original body
              : const ClientDirectoryScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: config.primaryColor,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Inicio'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Citas'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Clientes'),
        ],
      ),
    );
  }

  Widget _buildAppointmentsTab(List<Appointment> displayedAppointments) {
     return Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar cliente o servicio...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          
          // Status Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                _buildFilterChip('Todos', null),
                const SizedBox(width: 8),
                _buildFilterChip('Pendientes', 'pending'),
                const SizedBox(width: 8),
                _buildFilterChip('Confirmados', 'confirmed'),
                const SizedBox(width: 8),
                _buildFilterChip('En Progreso', 'in_progress'),
                const SizedBox(width: 8),
                _buildFilterChip('Completados', 'completed'),
                const SizedBox(width: 8),
                _buildFilterChip('Cancelados', 'cancelled'),
              ],
            ),
          ),
          const Divider(),

          // List
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : displayedAppointments.isEmpty
                  ? const Center(child: Text('No se encontraron citas.'))
                  : ListView.builder(
                      itemCount: displayedAppointments.length,
                      itemBuilder: (context, index) {
                        final appt = displayedAppointments[index];
                        
                        String displayStatus = appt.status.toUpperCase();
                        switch(appt.status.toLowerCase()) {
                          case 'confirmed': displayStatus = 'CONFIRMADA'; break;
                          case 'completed': displayStatus = 'COMPLETADA'; break;
                          case 'cancelled': displayStatus = 'CANCELADA'; break;
                          case 'pending': displayStatus = 'PENDIENTE'; break;
                          case 'in_progress': displayStatus = 'EN PROGRESO'; break;
                        }

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                          elevation: 2,
                          child: InkWell(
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
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          appt.service.name, 
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _getStatusColor(appt.status).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: _getStatusColor(appt.status)),
                                        ),
                                        child: Text(
                                          displayStatus,
                                          style: TextStyle(
                                            color: _getStatusColor(appt.status),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.person, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text('Cliente: ${appt.user?.name ?? "Desconocido"}'),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(appt.formattedDate),
                                    ],
                                  ),
                                  if (appt.assignedUser != null) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.assignment_ind, size: 16, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text('Asignado: ${appt.assignedUser!.name}'),
                                      ],
                                    ),
                                    ],
                                  if (appt.rating != null) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.star, size: 16, color: Colors.amber),
                                          const SizedBox(width: 4),
                                          Row(
                                            children: List.generate(5, (index) => Icon(
                                              index < appt.rating! ? Icons.star : Icons.star_border,
                                              color: Colors.amber,
                                              size: 14,
                                            )),
                                          ),
                                        ],
                                      ),
                                  ]
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      );
  }

  Widget _buildFilterChip(String label, String? statusValue) {
    final bool isSelected = _selectedStatus == statusValue;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() {
          _selectedStatus = selected ? statusValue : null; // Toggle off if clicking selected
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
