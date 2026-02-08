import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';

class CreateEmployeeScreen extends StatefulWidget {
  final Map<String, dynamic>? employee;

  const CreateEmployeeScreen({super.key, this.employee});

  @override
  State<CreateEmployeeScreen> createState() => _CreateEmployeeScreenState();
}

class _CreateEmployeeScreenState extends State<CreateEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _photoUrlController = TextEditingController(); // Added
  final ApiService _api = ApiService();
  bool _isLoading = false;
  
  List<dynamic> _availableServices = [];
  final List<int> _selectedServiceIds = [];
  
  XFile? _imageFile;
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();

  bool get _isEditing => widget.employee != null;

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageFile = pickedFile;
        _imageBytes = bytes;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.employee!['name'] ?? '';
      _emailController.text = widget.employee!['email'] ?? '';
      _photoUrlController.text = widget.employee!['profile_photo_url'] ?? ''; // Added
      // Populate selected services from employee data if available
      if (widget.employee!['services'] != null) {
        for (var s in widget.employee!['services']) {
          _selectedServiceIds.add(s['id']);
        }
      }
    }
    _fetchServices();
  }

  Future<void> _fetchServices() async {
    try {
      final response = await _api.get('services');
      if (mounted) {
        setState(() {
          _availableServices = response is List ? response : response['data'];
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando servicios: $e')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final fields = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'profile_photo_url': _photoUrlController.text.trim(), // Send URL if present
      };
      
      // Handle array fields for multipart (needs strictly string values keys like "service_ids[0]")
      // But ApiService.postMultipart takes Map<String, String>.
      // We need to manually construct the array keys.
      for (int i = 0; i < _selectedServiceIds.length; i++) {
        fields['service_ids[$i]'] = _selectedServiceIds[i].toString();
      }

      if (_passwordController.text.isNotEmpty) {
        fields['password'] = _passwordController.text;
      } else if (!_isEditing) {
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('La contraseña es requerida para nuevos empleados')),
         );
         setState(() => _isLoading = false);
         return;
      }

      if (_imageFile != null && _imageBytes != null) {
        // Use Multipart
        if (_isEditing) {
           await _api.postMultipartMethodPut(
             'employees/${widget.employee!['id']}', 
             fields, 
             fileBytes: _imageBytes,
             filename: _imageFile!.name,
             fileField: 'profile_photo'
           );
        } else {
           await _api.postMultipart(
             'employees', 
             fields, 
             fileBytes: _imageBytes,
             filename: _imageFile!.name,
             fileField: 'profile_photo'
           );
        }
      } else {
        // Use regular JSON if no image (but wait, service_ids array handling in JSON is different)
        // If we switch to JSON we need to pass List<int>.
        // Let's reset data map for JSON path
        final jsonData = {
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'service_ids': _selectedServiceIds,
          'profile_photo_url': _photoUrlController.text.trim(), // Added
        };
        if (_passwordController.text.isNotEmpty) jsonData['password'] = _passwordController.text;

        if (_isEditing) {
          await _api.put('employees/${widget.employee!['id']}', jsonData);
        } else {
          await _api.post('employees', jsonData);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEditing ? 'Empleado actualizado' : 'Empleado creado')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar Empleado' : 'Nuevo Empleado')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: _imageBytes != null
                            ? MemoryImage(_imageBytes!)
                            : (_photoUrlController.text.isNotEmpty
                                ? NetworkImage(_photoUrlController.text) as ImageProvider
                                : null),
                        child: _imageBytes == null && _photoUrlController.text.isEmpty
                            ? const Icon(Icons.person, size: 50, color: Colors.grey)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _photoUrlController,
                decoration: const InputDecoration(
                  labelText: 'O pegar URL de la foto',
                  prefixIcon: Icon(Icons.link),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nombre Completo'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Correo Electrónico'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: _isEditing ? 'Nueva Contraseña (Opcional)' : 'Contraseña',
                  hintText: _isEditing ? 'Dejar en blanco para no cambiar' : null
                ),
                obscureText: true,
              ),
              const SizedBox(height: 24),
              const Text('Asignar Servicios:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _availableServices.isEmpty 
                ? const Text('Cargando servicios o no hay servicios disponibles...', style: TextStyle(fontStyle: FontStyle.italic))
                : Card(
                    child: Column(
                      children: _availableServices.map((service) {
                        return CheckboxListTile(
                          title: Text(service['name'] ?? 'Sin nombre'),
                          subtitle: Text('\$${service['price'] ?? 0}'),
                          value: _selectedServiceIds.contains(service['id']),
                          onChanged: (bool? checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedServiceIds.add(service['id']);
                              } else {
                                _selectedServiceIds.remove(service['id']);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),

              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submit,
                      child: Text(_isEditing ? 'Guardar Cambios' : 'Crear Empleado'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
