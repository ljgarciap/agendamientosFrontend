import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'create_admin_screen.dart';
import 'create_company_screen.dart';

class CompanyDetailScreen extends StatefulWidget {
  final Map<String, dynamic> company;

  const CompanyDetailScreen({super.key, required this.company});

  @override
  State<CompanyDetailScreen> createState() => _CompanyDetailScreenState();
}

class _CompanyDetailScreenState extends State<CompanyDetailScreen> {
  final ApiService _api = ApiService();
  List<dynamic> _admins = [];
  bool _isLoadingAdmins = true;
  late Map<String, dynamic> _companyData;
  String _searchQuery = '';
  String _sortOrder = 'asc';

  @override
  void initState() {
    super.initState();
    _companyData = widget.company;
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    try {
      final response = await _api.get('companies/${_companyData['id']}/admins');
      if (mounted) {
        setState(() {
          _admins = response;
          _isLoadingAdmins = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAdmins = false);
    }
  }

  List<dynamic> _filterAndSortAdmins() {
    var filtered = _admins.where((a) {
      final name = a['name']?.toString().toLowerCase() ?? '';
      final email = a['email']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();

    filtered.sort((a, b) {
      final nameA = a['name']?.toString().toLowerCase() ?? '';
      final nameB = b['name']?.toString().toLowerCase() ?? '';
      return _sortOrder == 'asc' ? nameA.compareTo(nameB) : nameB.compareTo(nameA);
    });

    return filtered;
  }

  Future<void> _deleteCompany() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: const Text('¿Estás seguro de eliminar esta empresa? La acción no se puede deshacer fácilmente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm != true) return;

    try {
       await _api.delete('companies/${_companyData['id']}');
       if (mounted) {
         Navigator.pop(context, true); // Refresh list
       }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteAdmin(int adminId) async {
      final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Eliminar Admin'), actions: [TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Si'))]));
      if(confirm!=true) return;
      
      try {
        await _api.delete('companies/${_companyData['id']}/admins/$adminId');
        _fetchAdmins();
      } catch(e) { /* handle */ }
  }

  @override
  Widget build(BuildContext context) {
    final displayedAdmins = _filterAndSortAdmins();

    return Scaffold(
      appBar: AppBar(
        title: Text(_companyData['name'] ?? 'Detalles'),
        actions: [
           IconButton(
             icon: const Icon(Icons.edit),
             onPressed: () async {
                final result = await Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => CreateCompanyScreen(company: _companyData))
                );
                if (result == true) {
                   final updated = await _api.get('companies/${_companyData['id']}');
                   setState(() {
                      _companyData = updated;
                   });
                }
             },
           ),
           IconButton(
             icon: const Icon(Icons.delete),
             color: Colors.red,
             onPressed: _deleteCompany,
           )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: _companyData['logo_url'] != null
                  ? Image.network(_companyData['logo_url'], height: 100)
                  : const Icon(Icons.business, size: 100),
            ),
            // ... details display ...
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Administradores', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.person_add),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateAdminScreen(companyId: _companyData['id'], companyName: _companyData['name']),
                      ),
                    );
                    _fetchAdmins();
                  },
                )
              ],
            ),
            // Search and Sort Controls for Admins
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar admin...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.sort),
                  onSelected: (val) => setState(() => _sortOrder = val),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'asc', child: Text('A-Z')),
                    const PopupMenuItem(value: 'desc', child: Text('Z-A')),
                  ],
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: _isLoadingAdmins 
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: displayedAdmins.length,
                    itemBuilder: (ctx, i) {
                      final admin = displayedAdmins[i];
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(admin['name']),
                        subtitle: Text(admin['email']),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context, 
                                  MaterialPageRoute(
                                    builder: (_) => CreateAdminScreen(
                                      companyId: _companyData['id'], 
                                      companyName: _companyData['name'],
                                      user: admin,
                                    )
                                  )
                                );
                                if (result == true) {
                                  _fetchAdmins();
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteAdmin(admin['id']),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
            )
          ],
        ),
      ),
    );
  }
}
