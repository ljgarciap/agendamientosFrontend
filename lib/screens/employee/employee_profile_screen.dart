import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({super.key});

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = false;
  XFile? _imageFile;
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();
  
  // Stats
  double? _rating;
  String? _photoUrl;
  final TextEditingController _photoUrlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.user != null) {
        final response = await _api.get('employees/${auth.user!.id}');
        final data = response is Map ? (response['data'] ?? response) : response;
        setState(() {
          _rating = data['average_rating'] != null ? double.tryParse(data['average_rating'].toString()) : null;
          _photoUrl = data['profile_photo_url'];
          _photoUrlController.text = _photoUrl ?? '';
        });
      }
    } catch (e) {
      // Fallback or error
      print('Error loading profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageFile = pickedFile;
        _imageBytes = bytes;
      });
      // Do not auto upload, let user confirm with button
      // _uploadPhoto(); 
    }
  }

  Future<void> _saveProfile() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user == null) return;

    setState(() => _isLoading = true);
    try {
      final fields = {
        'profile_photo_url': _photoUrlController.text.trim(),
      };

      if (_imageFile != null && _imageBytes != null) {
        await _api.postMultipartMethodPut(
          'employees/${auth.user!.id}',
          fields,
          fileBytes: _imageBytes,
          filename: _imageFile!.name,
          fileField: 'profile_photo',
        );
      } else {
        // Just update URL via PUT
        await _api.put('employees/${auth.user!.id}', fields);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado')));
        // Clear file selection after successful upload
        setState(() {
           _imageFile = null;
           _imageBytes = null;
        });
        _loadProfile();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    if (user == null) return const Center(child: Text('No autenticado'));

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: _isLoading && _imageFile == null && _photoUrl == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                   Center(
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 60,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: _imageBytes != null
                                ? MemoryImage(_imageBytes!)
                                : (_photoUrlController.text.isNotEmpty
                                    ? NetworkImage(_photoUrlController.text) as ImageProvider
                                    : null),
                            child: _imageBytes == null && _photoUrlController.text.isEmpty
                                ? const Icon(Icons.person, size: 60, color: Colors.grey)
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 24),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // URL Input
                  TextFormField(
                    controller: _photoUrlController,
                    decoration: const InputDecoration(
                      labelText: 'O pegar URL de la foto',
                      prefixIcon: Icon(Icons.link),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    child: const Text('Actualizar Foto'),
                  ),
                  const SizedBox(height: 16),
                  Text(user.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Text(user.email, style: const TextStyle(fontSize: 16, color: Colors.grey)),
                  
                  const SizedBox(height: 32),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('Calificación Promedio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 8),
                          if (_rating != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_rating!.toStringAsFixed(1), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
                                const SizedBox(width: 8),
                                const Icon(Icons.star, color: Colors.amber, size: 48),
                              ],
                            )
                          else
                            const Text('Sin calificaciones aún', style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                  ),

                  // Other details could go here
                ],
              ),
            ),
    );
  }
}
