import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb is not strictly needed if we use bytes, but good practice.
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data'; // For Uint8List
import 'package:image_picker/image_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart'; 
import '../../providers/auth_provider.dart';
import '../../providers/config_provider.dart';
import '../../models/company_model.dart';
import '../../services/api_service.dart';

class CompanyProfileScreen extends StatefulWidget {
  const CompanyProfileScreen({super.key});

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends State<CompanyProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _aboutController = TextEditingController();
  final _addressController = TextEditingController();
  final _logoUrlController = TextEditingController();
  final _primaryColorController = TextEditingController(text: '#000000'); // Default black
  final _secondaryColorController = TextEditingController(text: '#009688'); // Default teal
  final _backgroundColorController = TextEditingController(text: '#FFFFFF'); // Default white
  final ApiService _api = ApiService();
  
  bool _isLoading = true;
  bool _isGeocoding = false; // To show loading during geocoding
  Company? _company;
  LatLng _pickedLocation = const LatLng(4.6097, -74.0817); // Default Bogota
  final MapController _mapController = MapController();
  
  XFile? _logoFile;
  Uint8List? _logoBytes;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickLogo() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _logoFile = pickedFile;
        _logoBytes = bytes;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchCompany();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aboutController.dispose();
    _addressController.dispose();
    _logoUrlController.dispose();
    _primaryColorController.dispose();
    _secondaryColorController.dispose();
    _backgroundColorController.dispose();
    super.dispose();
  }

  Future<void> _fetchCompany() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final companyId = auth.user?.companyId;

    if (companyId == null) {
      if (mounted) Navigator.pop(context);
      return;
    }

    try {
      final response = await _api.get('companies/$companyId');
      _company = Company.fromJson(response);
      
      _nameController.text = _company!.name;
      _aboutController.text = _company!.aboutUs ?? '';
      _addressController.text = _company!.address ?? '';
      _logoUrlController.text = _company!.logoUrl ?? '';
      _primaryColorController.text = _company!.primaryColorHex ?? '#000000';
      _secondaryColorController.text = _company!.secondaryColorHex ?? '#009688';
      _backgroundColorController.text = _company!.backgroundColorHex ?? '#FFFFFF';
      
      if (_company!.latitude != null && _company!.longitude != null) {
        _pickedLocation = LatLng(_company!.latitude!, _company!.longitude!);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando empresa: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _isValidHex(String? hex) {
    if (hex == null || hex.isEmpty) return false;
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    try {
      Color(int.parse(buffer.toString(), radix: 16));
      return true;
    } catch (e) {
      return false;
    }
  }

  Color _parseColor(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  Future<void> _searchAddress() async {
    final query = _addressController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('Ingresa una dirección primero')),
      );
      return;
    }

    setState(() => _isGeocoding = true);
    
    try {
      // Use backend proxy to avoid CORS issues on Web
      final dynamic response = await _api.get('geocode?q=$query');
      
      // Response is already decoded JSON (List)
      final List data = response as List;

      if (data.isNotEmpty) {
           final lat = double.parse(data[0]['lat']);
           final lon = double.parse(data[0]['lon']);
           
           setState(() {
             _pickedLocation = LatLng(lat, lon);
           });
           
           _mapController.move(_pickedLocation, 15.0);
           
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Ubicación encontrada')),
           );
        } else {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('No se encontraron resultados')),
           );
        }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error buscando dirección: $e')),
      );
    } finally {
      setState(() => _isGeocoding = false);
    }
  }

  void _pickColor() {
    showDialog(
      context: context,
      builder: (context) {
        Color currentColor = _isValidHex(_primaryColorController.text)
            ? _parseColor(_primaryColorController.text)
            : Colors.black;
            
        return AlertDialog(
          title: const Text('Selecciona un color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: currentColor,
              onColorChanged: (color) {
                // Convert Color to Hex string #RRGGBB
                final hex = '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
                _primaryColorController.text = hex;
                setState(() {});
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Listo'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  void _pickSecondaryColor() {
    showDialog(
      context: context,
      builder: (context) {
        Color currentColor = _isValidHex(_secondaryColorController.text)
            ? _parseColor(_secondaryColorController.text)
            : Colors.teal;
            
        return AlertDialog(
          title: const Text('Selecciona Color Secundario'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: currentColor,
              onColorChanged: (color) {
                final hex = '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
                _secondaryColorController.text = hex;
                setState(() {});
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Listo'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  void _pickBackgroundColor() {
    showDialog(
      context: context,
      builder: (context) {
        Color currentColor = _isValidHex(_backgroundColorController.text)
            ? _parseColor(_backgroundColorController.text)
            : Colors.white;
            
        return AlertDialog(
          title: const Text('Selecciona Color de Fondo'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: currentColor,
              onColorChanged: (color) {
                final hex = '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
                _backgroundColorController.text = hex;
                setState(() {});
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Listo'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final fields = {
        'name': _nameController.text.trim(),
        'about_us': _aboutController.text.trim(),
        'address': _addressController.text.trim(),
        'logo_url': _logoUrlController.text.trim(), // Send URL text anyway
        'primary_color_hex': _primaryColorController.text.trim(),
        'secondary_color_hex': _secondaryColorController.text.trim(),
        'background_color_hex': _backgroundColorController.text.trim(),
        'latitude': _pickedLocation.latitude.toString(),
        'longitude': _pickedLocation.longitude.toString(),
      };

      if (_logoFile != null && _logoBytes != null) {
        await _api.postMultipartMethodPut(
          'companies/${_company!.id}',
          fields,
          fileBytes: _logoBytes,
          filename: _logoFile!.name,
          fileField: 'logo',
        );
      } else {
        // Regular JSON put
        // Create typed map for JSON 
        final Map<String, dynamic> data = Map.from(fields);
        // Fix numeric types if needed (though API might handle strings too, safe to cast)
        data['latitude'] = _pickedLocation.latitude;
        data['longitude'] = _pickedLocation.longitude;
        
        await _api.put('companies/${_company!.id}', data);
      }

      if (mounted) {
        // Refresh global config (Theme, Logo, etc.)
        await Provider.of<ConfigProvider>(context, listen: false).selectCompany(_company!.id);

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('¡Éxito!'),
            content: const Text('Perfil de empresa actualizado correctamente.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error actualizando perfil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil de Empresa')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildIdentitySection(),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              
              const Text('Diseño y Personalización', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              _buildDesignWithPreview(),
              
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              
              _buildLocationSection(),
              const SizedBox(height: 32),
              _buildSaveButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesignWithPreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // If we have distinct width, put them side by side
        if (constraints.maxWidth > 800) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Color Inputs
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Colores de la Marca', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 16),
                    _buildDesignInputs(),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              // Live Preview
              Column(
                children: [
                  const Text('Vista Previa', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildPreviewWidget(),
                ],
              ),
            ],
          );
        } else {
          // Mobile: Stacked
          return Column(
            children: [
               _buildDesignInputs(),
               const SizedBox(height: 32),
               const Text('Vista Previa', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
               const SizedBox(height: 16),
               Center(child: _buildPreviewWidget()),
            ],
          );
        }
      },
    );
  }

  Widget _buildIdentitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Información General', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Nombre de la Empresa',
            helperText: 'Nombre público visible para los clientes',
            border: OutlineInputBorder(),
          ),
          validator: (v) => v!.isEmpty ? 'Requerido' : null,
        ),
        const SizedBox(height: 24),
        
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             GestureDetector(
                onTap: _pickLogo,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                    image: _logoBytes != null
                        ? DecorationImage(image: MemoryImage(_logoBytes!), fit: BoxFit.cover)
                        : (_logoUrlController.text.isNotEmpty
                            ? DecorationImage(image: NetworkImage(_logoUrlController.text), fit: BoxFit.cover)
                            : null),
                  ),
                  child: _logoBytes == null && _logoUrlController.text.isEmpty
                      ? const Icon(Icons.add_a_photo, size: 30, color: Colors.grey)
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _logoUrlController,
                  decoration: const InputDecoration(
                    labelText: 'URL del Logo',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _aboutController,
          decoration: const InputDecoration(
            labelText: 'Sobre Nosotros',
            helperText: 'Breve descripción de tu negocio',
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
          maxLines: 3,
          maxLength: 500,
        ),
      ],
    );
  }

  Widget _buildDesignInputs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         // Primary Color Field
          TextFormField(
            controller: _primaryColorController,
            decoration: InputDecoration(
              labelText: 'Color Principal',
              helperText: 'Encabezados y títulos',
              border: const OutlineInputBorder(),
              suffixIcon: GestureDetector(
                onTap: _pickColor,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _isValidHex(_primaryColorController.text) 
                        ? _parseColor(_primaryColorController.text) 
                        : Colors.transparent,
                    border: Border.all(color: Colors.grey),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            onChanged: (_) => setState(() {}), 
            validator: (v) => !_isValidHex(v) ? 'Hex inválido' : null,
          ),

          const SizedBox(height: 16),

          // Secondary Color Field
          TextFormField(
            controller: _secondaryColorController,
            decoration: InputDecoration(
              labelText: 'Color Secundario',
              helperText: 'Botones y acentos',
              border: const OutlineInputBorder(),
              suffixIcon: GestureDetector(
                onTap: _pickSecondaryColor,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _isValidHex(_secondaryColorController.text) 
                        ? _parseColor(_secondaryColorController.text) 
                        : Colors.transparent,
                    border: Border.all(color: Colors.grey),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) => !_isValidHex(v) ? 'Hex inválido' : null,
          ),

          const SizedBox(height: 16),

          // Background Color Field
          TextFormField(
            controller: _backgroundColorController,
            decoration: InputDecoration(
              labelText: 'Color de Fondo',
              helperText: 'Fondo de pantalla',
              border: const OutlineInputBorder(),
              suffixIcon: GestureDetector(
                onTap: _pickBackgroundColor,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _isValidHex(_backgroundColorController.text) 
                        ? _parseColor(_backgroundColorController.text) 
                        : Colors.transparent,
                    border: Border.all(color: Colors.grey),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) => !_isValidHex(v) ? 'Hex inválido' : null,
          ),

          const SizedBox(height: 24),
          const Text('Vista Previa: Tarjeta de Inicio', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          CompanyCardPreviewWidget(
            name: _nameController.text,
            aboutUs: _aboutController.text,
            primaryColor: _isValidHex(_primaryColorController.text) ? _parseColor(_primaryColorController.text) : Colors.black,
            backgroundColor: _isValidHex(_backgroundColorController.text) ? _parseColor(_backgroundColorController.text) : Colors.white,
            logoUrl: _logoUrlController.text,
            logoBytes: _logoBytes,
          ),
      ],
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ubicación', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(
          children: [
             Expanded(
               child: TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Dirección física', 
                    hintText: 'Ej. Calle 123 # 45-67',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
             ),
             const SizedBox(width: 8),
             ElevatedButton(
               onPressed: _isGeocoding ? null : _searchAddress,
               style: ElevatedButton.styleFrom(
                 padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
               ),
               child: _isGeocoding 
                 ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                 : const Icon(Icons.search),
             ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _pickedLocation,
                initialZoom: 15.0,
                // Fix scrolling issue: Disable ALL map interactions (pan, zoom, rotate).
                // This ensures the map acts like a static image for scrolling purposes,
                // but simpler onTap still works for ensuring the scroll view gets all drag events.
                interactionOptions: const InteractionOptions(
                   flags: InteractiveFlag.none,
                ),
                onTap: (tapPosition, point) {
                   setState(() => _pickedLocation = point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.agendamientos',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pickedLocation,
                      width: 50,
                      height: 50,
                      child: const Icon(Icons.location_on, color: Colors.blue, size: 50),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('Coordenadas: ${_pickedLocation.latitude.toStringAsFixed(5)}, ${_pickedLocation.longitude.toStringAsFixed(5)}', 
          style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildPreviewWidget() {
    return ColorPreviewWidget(
      primaryColor: _isValidHex(_primaryColorController.text) ? _parseColor(_primaryColorController.text) : Colors.black,
      secondaryColor: _isValidHex(_secondaryColorController.text) ? _parseColor(_secondaryColorController.text) : Colors.teal,
      backgroundColor: _isValidHex(_backgroundColorController.text) ? _parseColor(_backgroundColorController.text) : Colors.white,
      logoUrl: _logoUrlController.text,
      logoBytes: _logoBytes,
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isValidHex(_primaryColorController.text) ? _parseColor(_primaryColorController.text) : null,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 20),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        child: const Text('Guardar Cambios'),
      ),
    );
  }
}


// --- Helper Widget for Card Preview ---
class CompanyCardPreviewWidget extends StatelessWidget {
  final String name;
  final String aboutUs;
  final Color primaryColor;
  final Color backgroundColor;
  final String logoUrl;
  final Uint8List? logoBytes;

  const CompanyCardPreviewWidget({
    super.key,
    required this.name,
    required this.aboutUs,
    required this.primaryColor,
    required this.backgroundColor,
    required this.logoUrl,
    this.logoBytes,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      color: backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.5),
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.all(8),
          child: logoBytes != null
              ? Image.memory(logoBytes!, fit: BoxFit.contain)
              : (logoUrl.isNotEmpty
                  ? Image.network(logoUrl, fit: BoxFit.contain, errorBuilder: (_,__,___) => Icon(Icons.business, color: primaryColor))
                  : Icon(Icons.business, color: primaryColor)),
        ),
        title: Text(
          name.isNotEmpty ? name : 'Nombre Empresa',
          style: TextStyle(
            fontWeight: FontWeight.bold, 
            fontSize: 16,
            color: primaryColor,
          ),
        ),
        subtitle: Text(
          aboutUs.isNotEmpty ? aboutUs : 'Descripción corta de la empresa...',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: primaryColor.withOpacity(0.7)),
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: primaryColor.withOpacity(0.5)),
      ),
    );
  }
}

class ColorPreviewWidget extends StatelessWidget {
  final Color primaryColor;
  final Color secondaryColor;
  final Color backgroundColor;
  final String logoUrl;
  final Uint8List? logoBytes;

  const ColorPreviewWidget({
    super.key,
    required this.primaryColor,
    required this.secondaryColor,
    required this.backgroundColor,
    required this.logoUrl,
    this.logoBytes,
  });

  @override
  Widget build(BuildContext context) {
    // Determine if background is dark to adjust text color
    final bool isDark = backgroundColor.computeLuminance() < 0.5;
    final Color textColor = isDark ? Colors.white : Colors.black87;

    return Container(
      width: 250,
      height: 450,
      decoration: BoxDecoration(
        color: backgroundColor, // Live Background Color
        border: Border.all(color: Colors.grey.shade300, width: 8),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          children: [
            // Fake Status Bar
            Container(height: 20, color: Colors.black26),
            
            // Live AppBar
            Container(
              height: 50,
              color: primaryColor, // Live Primary Color
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  const Icon(Icons.menu, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  const Text('Tu Empresa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  const Icon(Icons.notifications, color: Colors.white, size: 20),
                ],
              ),
            ),

            // Live Body Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Fake Greeting
                    Row(
                      children: [
                        CircleAvatar(
                           radius: 16, 
                           backgroundColor: Colors.grey.shade300,
                           backgroundImage: logoBytes != null 
                             ? MemoryImage(logoBytes!) 
                             : (logoUrl.isNotEmpty ? NetworkImage(logoUrl) : null) as ImageProvider?,
                           child: (logoBytes == null && logoUrl.isEmpty) 
                              ? Icon(Icons.business, size: 16, color: Colors.grey.shade600)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hola, Cliente', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: textColor)),
                            Text('Bienvenido de nuevo', style: TextStyle(fontSize: 10, color: textColor.withOpacity(0.7))),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Fake Card
                    Container(
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(isDark ? 0.1 : 0.8),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                         children: [
                           Container(
                             width: 40, 
                             height: 40, 
                             decoration: BoxDecoration(
                               color: primaryColor.withOpacity(0.1), // Tinted with primary
                               borderRadius: BorderRadius.circular(8)
                             ),
                             child: Icon(Icons.calendar_today, color: primaryColor, size: 20),
                           ),
                           const SizedBox(width: 10),
                           Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             mainAxisAlignment: MainAxisAlignment.center,
                             children: [
                               Text('Próxima Cita', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: textColor)),
                               Text('Mañana, 10:00 AM', style: TextStyle(fontSize: 10, color: textColor.withOpacity(0.7))),
                             ],
                           )
                         ],
                      ),
                    ),

                    const Spacer(),
                    
                    // Fake FAB
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: secondaryColor, // Live Secondary Color
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4, offset: const Offset(0, 2))],
                        ),
                        child: const Icon(Icons.add, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Fake Navigation Bar
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                   Icon(Icons.home, color: primaryColor, size: 20), // Active item uses Primary
                   const Icon(Icons.search, color: Colors.grey, size: 20),
                   const Icon(Icons.person, color: Colors.grey, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
