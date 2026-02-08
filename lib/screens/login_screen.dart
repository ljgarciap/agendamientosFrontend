import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/config_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final config = Provider.of<ConfigProvider>(context, listen: false);
      // Validar si hay empresa seleccionada
      // Si NO hay empresa, asumimos intento de login Global/SuperAdmin
      
      await Provider.of<AuthProvider>(context, listen: false).login(
        _emailController.text.trim(),
        _passwordController.text,
        config.selectedCompanyId, // Can be null
      );
      
      // Check for multiple roles
      if (mounted) {
         final auth = Provider.of<AuthProvider>(context, listen: false);
         final user = auth.user;
         
         if (user != null && user.roles.length > 1) {
            // Show selection dialog
            await showDialog(
              context: context,
              barrierDismissible: false, // Force selection
              builder: (ctx) => AlertDialog(
                title: const Text('Selecciona tu Perfil'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: user.roles.map((role) {
                    // Map role names to friendly text
                    String label = role == 'client' ? 'Cliente' : (role == 'user' ? 'Empleado / Profesional' : role);
                    IconData icon = role == 'client' ? Icons.person : Icons.work;
                    
                    return ListTile(
                      leading: Icon(icon),
                      title: Text(label),
                      onTap: () {
                        auth.setActiveRole(role);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }).toList(),
                ),
              ),
            );
         }
      }

      // Login successful, pop the login screen.
      // AuthWrapper (at root) will update to show home screen.
      if (mounted) {
         Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Ocurrió un error inesperado.';
        
        // Simple string parsing of the Exception from ApiService
        final String errorStr = e.toString();
        
        if (errorStr.contains('401')) {
          errorMessage = 'Credenciales incorrectas. Verifica tu correo y contraseña.';
        } else if (errorStr.contains('403')) {
           errorMessage = 'No tienes permisos para acceder a esta empresa.';
        } else if (errorStr.contains('404')) {
           errorMessage = 'Servicio no disponible o usuario no encontrado.';
        } else if (errorStr.contains('422')) {
           errorMessage = 'Datos inválidos. Verifica el formato del correo.';
        } else if (errorStr.contains('500')) {
           errorMessage = 'Error del servidor. Intenta más tarde.';
        } else if (errorStr.contains('SocketException') || errorStr.contains('ClientException')) {
           errorMessage = 'Error de conexión. Revisa tu internet.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(child: Text(errorMessage, style: const TextStyle(color: Colors.white))),
              ],
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = Provider.of<AuthProvider>(context).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar Sesión')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
                if (Provider.of<ConfigProvider>(context).selectedCompanyId != null) ...[
                   if (Provider.of<ConfigProvider>(context).logoUrl.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Image.network(
                          Provider.of<ConfigProvider>(context).logoUrl,
                          height: 100,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(Icons.business, size: 80, color: Colors.grey),
                        ),
                      ),
                   Text(
                     'Ingresando a: ${Provider.of<ConfigProvider>(context).appName}',
                     style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
                   )
                ] else
                   Tooltip(
                     message: 'Acceso Administrativo BDA',
                     child: Icon(Icons.shield_outlined, color: Colors.grey[400], size: 60),
                   ),
               const SizedBox(height: 24),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Correo Electrónico'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) =>
                    value!.isEmpty ? 'Por favor ingrese su correo' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                obscureText: true,
                validator: (value) =>
                    value!.isEmpty ? 'Por favor ingrese su contraseña' : null,
              ),
              const SizedBox(height: 24),
              isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Iniciar Sesión'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
