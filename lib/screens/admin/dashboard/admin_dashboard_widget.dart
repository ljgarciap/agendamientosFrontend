import 'package:flutter/material.dart';
import '../../../services/data_service.dart';

// Actually, user didn't ask for charts explicitly, just a dashboard. I'll use cards first.
// If charts are needed I'd have to add fl_chart to pubspec. Let's use simple indicators.

class AdminDashboardWidget extends StatefulWidget {
  const AdminDashboardWidget({super.key});

  @override
  State<AdminDashboardWidget> createState() => _AdminDashboardWidgetState();
}

class _AdminDashboardWidgetState extends State<AdminDashboardWidget> {
  final DataService _dataService = DataService();
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    try {
      final stats = await _dataService.getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando estadísticas: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Parse stats
    final activeClients = _stats['active_clients'] ?? 0;
    final totalAppointments = _stats['total_appointments'] ?? 0;
    final revenue = _stats['revenue'] ?? 0;
    final topServices = _stats['top_services'] as List? ?? [];
    final topEmployees = _stats['top_employees'] as List? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resumen General', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          // KPI Cards
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.5,
            children: [
              _buildKpiCard('Clientes Activos', activeClients.toString(), Icons.people, Colors.blue),
              _buildKpiCard('Citas Totales', totalAppointments.toString(), Icons.calendar_today, Colors.orange),
              _buildKpiCard('Ingresos Totales', '\$${revenue.toString()}', Icons.attach_money, Colors.green),
              // _buildKpiCard('Avg Rating', '4.8', Icons.star, Colors.amber), // Placeholder
            ],
          ),

          const SizedBox(height: 24),
          const Text('Servicios Más Solicitados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          topServices.isEmpty 
              ? const Text('No hay datos suficientes', style: TextStyle(fontStyle: FontStyle.italic))
              : Column(
                  children: topServices.map((s) {
                    final count = s['appointments_count'] ?? 0;
                    return ListTile(
                      leading: const Icon(Icons.work, color: Colors.purple),
                      title: Text(s['name'] ?? 'Servicio'),
                      trailing: Chip(label: Text('$count citas')),
                    );
                  }).toList(),
                ),

          const SizedBox(height: 24),
          const Text('Top Empleados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          topEmployees.isEmpty 
              ? const Text('No hay datos suficientes', style: TextStyle(fontStyle: FontStyle.italic))
              : Column(
                  children: topEmployees.map((e) {
                    final count = e['assigned_appointments_count'] ?? 0;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: e['profile_photo_url'] != null ? NetworkImage(e['profile_photo_url']) : null,
                        child: e['profile_photo_url'] == null ? Text(e['name'][0]) : null,
                      ),
                      title: Text(e['name'] ?? 'Empleado'),
                      trailing: Chip(label: Text('$count citas')),
                    );
                  }).toList(),
                ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0), // Reduced padding
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min, // Hug content
          children: [
            Icon(icon, size: 28, color: color), // Slightly smaller icon
            const SizedBox(height: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value, 
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title, 
              style: TextStyle(fontSize: 12, color: Colors.grey[600]), 
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
