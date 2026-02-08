import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

class CreateServiceScreen extends StatefulWidget {
  final Map<String, dynamic>? service; // If null, create mode

  const CreateServiceScreen({super.key, this.service});

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _detailController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();
  String _locationType = 'delivery'; // Default
  final ApiService _api = ApiService();
  bool _isLoading = false;

  XFile? _imageFile;
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();

  bool get _isEditing => widget.service != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.service!['name'] ?? '';
      _detailController.text = widget.service!['detail'] ?? '';
      _categoryController.text = widget.service!['category'] ?? '';
      _priceController.text = widget.service!['price']?.toString() ?? '';
      _durationController.text = widget.service!['duration_minutes']?.toString() ?? '';
      _locationType = widget.service!['location_type'] ?? 'delivery';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _detailController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _imageFile = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final Map<String, String> fields = {
        'name': _nameController.text.trim(),
        'detail': _detailController.text.trim(),
        'category': _categoryController.text.trim(),
        'price': _priceController.text.trim(),
        'duration_minutes': _durationController.text.trim().isEmpty ? '30' : _durationController.text.trim(),
        'location_type': _locationType,
        'icon': 'default_icon',
      };

      if (_isEditing) {
         if (_imageBytes != null) {
            await _api.postMultipartMethodPut(
              'services/${widget.service!['id']}',
              fields,
              fileBytes: _imageBytes,
              filename: _imageFile?.name ?? 'service_image.jpg',
              fileField: 'image'
            );
         } else {
            // Should properly handle types for put if not multipart.
            // But API service put expects Map<String, dynamic>.
            // We need to convert types back if using simple PUT
             final data = {
                'name': _nameController.text.trim(),
                'detail': _detailController.text.trim(),
                'category': _categoryController.text.trim(),
                'price': double.tryParse(_priceController.text) ?? 0,
                'duration_minutes': int.tryParse(_durationController.text) ?? 30,
                'location_type': _locationType,
                'icon': 'default_icon',
             };
            await _api.put('services/${widget.service!['id']}', data);
         }
      } else {
        if (_imageBytes != null) {
           await _api.postMultipart(
              'services',
              fields,
              fileBytes: _imageBytes,
              filename: _imageFile?.name ?? 'service_image.jpg',
              fileField: 'image'
           );
        } else {
           final data = {
                'name': _nameController.text.trim(),
                'detail': _detailController.text.trim(),
                'category': _categoryController.text.trim(),
                'price': double.tryParse(_priceController.text) ?? 0,
                'duration_minutes': int.tryParse(_durationController.text) ?? 30,
                'location_type': _locationType,
                'icon': 'default_icon',
             };
          await _api.post('services', data);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEditing ? 'Servicio actualizado' : 'Servicio creado')),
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
      appBar: AppBar(title: Text(_isEditing ? 'Editar Servicio' : 'Nuevo Servicio')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[400]!),
                    image: _imageBytes != null
                        ? DecorationImage(image: MemoryImage(_imageBytes!), fit: BoxFit.cover)
                        : (widget.service != null && widget.service!['image_url'] != null)
                             ? DecorationImage(
                                 image: NetworkImage(widget.service!['image_url']),
                                 fit: BoxFit.cover,
                               )
                             : null,
                  ),
                  child: _imageBytes == null && (widget.service == null || widget.service!['image_url'] == null)
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, size: 50, color: Colors.grey),
                            Text('Toca para agregar imagen', style: TextStyle(color: Colors.grey)),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nombre del Servicio'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(labelText: 'Categoría (ej. Corte, Masaje)'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Precio', prefixText: '\$'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(labelText: 'Duración (minutos)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _locationType,
                decoration: const InputDecoration(labelText: 'Tipo de Ubicación'),
                items: const [
                  DropdownMenuItem(value: 'onsite', child: Text('En Sede (Local)')),
                  DropdownMenuItem(value: 'delivery', child: Text('A Domicilio')),
                  DropdownMenuItem(value: 'both', child: Text('Ambos (Local o Domicilio)')),
                ],
                onChanged: (v) => setState(() => _locationType = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _detailController,
                decoration: const InputDecoration(labelText: 'Descripción'),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submit,
                      child: Text(_isEditing ? 'Guardar Cambios' : 'Crear Servicio'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
