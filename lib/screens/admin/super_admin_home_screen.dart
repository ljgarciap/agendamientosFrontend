import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/config_provider.dart';
import 'create_company_screen.dart';
import 'company_detail_screen.dart';

class SuperAdminHomeScreen extends StatefulWidget {
  const SuperAdminHomeScreen({super.key});

  @override
  State<SuperAdminHomeScreen> createState() => _SuperAdminHomeScreenState();
}

class _SuperAdminHomeScreenState extends State<SuperAdminHomeScreen> {
  String _searchQuery = '';
  String _sortOrder = 'asc'; // 'asc' or 'desc'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final config = Provider.of<ConfigProvider>(context, listen: false);
      config.clearSelection(); // Reset branding to default
      config.fetchCompanies();
    });
  }

  List<dynamic> _filterAndSortCompanies(List<dynamic> companies) {
    var filtered = companies.where((c) {
      final name = c['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    filtered.sort((a, b) {
      final nameA = a['name']?.toString().toLowerCase() ?? '';
      final nameB = b['name']?.toString().toLowerCase() ?? '';
      return _sortOrder == 'asc' ? nameA.compareTo(nameB) : nameB.compareTo(nameA);
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<ConfigProvider>(context);
    final displayedCompanies = _filterAndSortCompanies(config.availableCompanies);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Super Admin'),
        actions: [
           PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (val) => setState(() => _sortOrder = val),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'asc', child: Text('Nombre A-Z')),
              const PopupMenuItem(value: 'desc', child: Text('Nombre Z-A')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => config.fetchCompanies(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<ConfigProvider>(context, listen: false).clearSelection();
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          )
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar empresa...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
        ),
      ),
      body: config.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: displayedCompanies.length,
              itemBuilder: (context, index) {
                final company = displayedCompanies[index];
                return Card(
                  child: ListTile(
                    leading: company['logo_url'] != null
                        ? Image.network(company['logo_url'], width: 40, height: 40, errorBuilder: (_,__,___) => const Icon(Icons.business))
                        : const Icon(Icons.business),
                    title: Text(company['name'] ?? 'Empresa'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      // Navigate to details to assign admins
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CompanyDetailScreen(company: company),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateCompanyScreen()),
          );
          if (result == true) {
            config.fetchCompanies();
          }
        },
      ),
    );
  }
}
