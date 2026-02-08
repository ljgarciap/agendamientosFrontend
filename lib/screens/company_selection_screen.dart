import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/config_provider.dart';
import 'welcome_screen.dart';
import 'login_screen.dart';

class CompanySelectionScreen extends StatefulWidget {
  const CompanySelectionScreen({super.key});

  @override
  State<CompanySelectionScreen> createState() => _CompanySelectionScreenState();
}

class _CompanySelectionScreenState extends State<CompanySelectionScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final config = Provider.of<ConfigProvider>(context, listen: false);
      config.clearSelection(); // Ensure we start with neutral branding
      config.fetchCompanies();
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<ConfigProvider>(context);
    
    // Filter logic
    final allCompanies = config.availableCompanies;
    final recentCompanies = config.recentCompanies;
    
    final filteredCompanies = allCompanies.where((c) {
      final name = c['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF42A5F5)],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Ultra-Compact Header
              Center(
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 36, // Even smaller
                  errorBuilder: (context, error, stackTrace) {
                    return const Text(
                      '{softclass}',
                      style: TextStyle(
                        fontSize: 28, 
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'Courier',
                      ),
                    );
                  },
                ),
              ),
              const Text(
                'Sistema de Agendamientos',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12, 
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 16),
              
              // Search Bar - Very tight
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Container(
                  height: 44, 
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Buscar empresa...',
                      filled: true,
                      fillColor: Colors.white,
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF1976D2), size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8F9FA), // Off-white for premium feel
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                    child: config.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              // Recents Section
                              if (_searchQuery.isEmpty && recentCompanies.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.history, size: 20, color: Colors.black54),
                                    const SizedBox(width: 8),
                                    Text('Tus Lugares Recientes', 
                                      style: TextStyle(
                                        fontSize: 18, 
                                        fontWeight: FontWeight.bold, 
                                        color: Colors.blueGrey[800]
                                      )
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 110,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: recentCompanies.length,
                                    separatorBuilder: (_,__) => const SizedBox(width: 20),
                                    itemBuilder: (context, index) {
                                      final company = recentCompanies[index];
                                      return GestureDetector(
                                        onTap: () => config.selectCompany(company['id']),
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 72,
                                              height: 72,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.08), 
                                                    blurRadius: 8, 
                                                    offset: const Offset(0, 4)
                                                  )
                                                ],
                                                border: Border.all(color: Colors.white, width: 2),
                                              ),
                                              padding: const EdgeInsets.all(12),
                                              child: company['logo_url'] != null
                                                  ? Image.network(company['logo_url'], fit: BoxFit.contain)
                                                  : const Icon(Icons.business, color: Color(0xFF1976D2)),
                                            ),
                                            const SizedBox(height: 8),
                                            SizedBox(
                                              width: 80,
                                              child: Text(
                                                company['name'] ?? '',
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                              ),
                                            )
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 32),
                              ],

                              // All Companies List
                              Row(
                                children: [
                                  const Icon(Icons.business_center, size: 20, color: Colors.black54),
                                  const SizedBox(width: 8),
                                  Text('Todas las Empresas', 
                                    style: TextStyle(
                                      fontSize: 18, 
                                      fontWeight: FontWeight.bold, 
                                      color: Colors.blueGrey[800]
                                    )
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              ...filteredCompanies.map((company) {
                                  final bgColor = _hexToColor(company['background_color_hex'], defaultColor: Colors.white);
                                  final primaryColor = _hexToColor(company['primary_color_hex'], defaultColor: Colors.black87);

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.03),
                                          blurRadius: 10,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Card(
                                      elevation: 0,
                                      color: bgColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        side: BorderSide(color: Colors.black.withOpacity(0.05)),
                                      ),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.all(16),
                                        leading: Container(
                                          width: 60,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.9),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: company['logo_url'] != null
                                              ? Image.network(company['logo_url'], fit: BoxFit.contain)
                                              : Icon(Icons.business, color: primaryColor),
                                        ),
                                        title: Text(
                                          company['name'] ?? 'Empresa',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold, 
                                            fontSize: 18,
                                            color: primaryColor,
                                          ),
                                        ),
                                        subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 4.0),
                                          child: Text(
                                            company['about_us'] ?? 'Toca para ingresar y agendar tu servicio', 
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 13, color: primaryColor.withOpacity(0.7), height: 1.3),
                                          ),
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: primaryColor.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.arrow_forward_ios, size: 14, color: primaryColor),
                                        ),
                                        onTap: () => config.selectCompany(company['id']),
                                      ),
                                    ),
                                  );
                              }).toList(),
                              
                              if (filteredCompanies.isEmpty)
                                 Padding(
                                   padding: const EdgeInsets.all(40.0),
                                   child: Center(
                                     child: Column(
                                       children: [
                                         Icon(Icons.search_off, size: 60, color: Colors.grey[300]),
                                         const SizedBox(height: 16),
                                         const Text('No encontramos empresas coincidentes', 
                                           style: TextStyle(color: Colors.grey, fontSize: 16)),
                                       ],
                                     )
                                   ),
                                 ),
                                 
                              const SizedBox(height: 40),
                            ],
                          ),
                  ),
                ),
              ),
              
              // Sticky Footer (Now integrated with the background)
              Container(
                width: double.infinity,
                color: const Color(0xFFF8F9FA),
                padding: const EdgeInsets.only(bottom: 24, top: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () {}, // Could open URL
                      child: Text(
                        'www.softclass.co',
                        style: TextStyle(
                          color: Colors.blueGrey[400], 
                          fontSize: 14, 
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () {
                         Provider.of<ConfigProvider>(context, listen: false).clearSelection();
                         Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                         );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blueGrey[50],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.admin_panel_settings_outlined, color: Colors.blueGrey[300], size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _hexToColor(String? hexString, {Color defaultColor = Colors.white}) {
    if (hexString == null) return defaultColor;
    try {
      final buffer = StringBuffer();
      // Validate format 0xFF... or #... or just hex
      String hexParams = hexString.replaceAll("#", "");
      if (hexParams.startsWith("0x")) {
         hexParams = hexParams.substring(2);
      }
      
      if (hexParams.length == 6) {
        buffer.write('FF');
        buffer.write(hexParams);
      } else if (hexParams.length == 8) {
        buffer.write(hexParams);
      } else {
        return defaultColor; // Fallback
      }
      
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (e) {
      return defaultColor; // Fallback
    }
  }
}
