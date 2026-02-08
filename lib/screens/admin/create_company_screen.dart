import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';

class CreateCompanyScreen extends StatefulWidget {
  final Map<String, dynamic>? company; // If null, create mode; else edit mode

  const CreateCompanyScreen({super.key, this.company});

  @override
  State<CreateCompanyScreen> createState() => _CreateCompanyScreenState();
}

class _CreateCompanyScreenState extends State<CreateCompanyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _logoUrlController = TextEditingController();
  final _aboutUsController = TextEditingController();
  Color _primaryColor = Colors.blue; 
  final ApiService _api = ApiService();
  bool _isLoading = false;

  bool get _isEditing => widget.company != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.company!['name'] ?? '';
      _logoUrlController.text = widget.company!['logo_url'] ?? '';
      _aboutUsController.text = widget.company!['about_us'] ?? '';
      if (widget.company!['primary_color_hex'] != null) {
         try {
           _primaryColor = Color(int.parse(widget.company!['primary_color_hex']));
         } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _logoUrlController.dispose();
    _aboutUsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      
      final data = {
        'name': _nameController.text.trim(),
        'logo_url': _logoUrlController.text.trim().isEmpty ? null : _logoUrlController.text.trim(),
        'primary_color_hex': '0x${_primaryColor.value.toRadixString(16).padLeft(8, '0')}',
        'about_us': _aboutUsController.text.trim().isEmpty ? null : _aboutUsController.text.trim(),
      };

      if (_isEditing) {
         await _api.put('companies/${widget.company!['id']}', data);
      } else {
         await _api.post('companies', data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(_isEditing ? 'Empresa actualizada' : 'Empresa creada exitosamente')),
        );
        Navigator.pop(context, true); // Return true to refresh list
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

  void _pickColor() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar Color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _primaryColor,
            onColorChanged: (color) => setState(() => _primaryColor = color),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Listo'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar Empresa' : 'Crear Nueva Empresa')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nombre de la Empresa'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _logoUrlController,
                decoration: const InputDecoration(
                  labelText: 'URL del Logo (Opcional)',
                  hintText: 'https://ejemplo.com/logo.png',
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Color Primario'),
                subtitle: Text('#${_primaryColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}'),
                trailing: Container(
                  width: 40, 
                  height: 40, 
                  decoration: BoxDecoration(color: _primaryColor, shape: BoxShape.circle, border: Border.all(color: Colors.grey))
                ),
                onTap: _pickColor,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _aboutUsController,
                decoration: const InputDecoration(labelText: 'Sobre Nosotros (Opcional)'),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submit,
                      child: Text(_isEditing ? 'Actualizar Empresa' : 'Crear Empresa'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
