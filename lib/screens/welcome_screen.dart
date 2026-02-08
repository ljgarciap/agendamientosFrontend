import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/config_provider.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<ConfigProvider>(context);

    if (config.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Back Button (Change Company)
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                     // Go back to selection and clear selection
                     // AuthWrapper will handle navigation when selectedCompanyId becomes null
                     Provider.of<ConfigProvider>(context, listen: false).clearSelection();
                  },
                  tooltip: 'Cambiar Empresa',
                ),
              ),
              const Spacer(),
              // Logo
              if (config.logoUrl.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: Image.network(
                    config.logoUrl,
                    height: 120,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(Icons.business, size: 100, color: config.primaryColor);
                    },
                  ),
                )
              else
                 Icon(Icons.business, size: 100, color: config.primaryColor),
              
              const SizedBox(height: 24),
              
              // App/Company Name
              Text(
                config.appName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: config.primaryColor,
                ),
              ),
              if (config.companyName != 'SoftClass' && config.companyName.isNotEmpty) // Don't show default if not customized
                Text(
                  config.companyName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
              
              const SizedBox(height: 32),
              
              // About Us
              Text(
                config.aboutUs,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              
              const Spacer(),
              
              // Buttons
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: config.primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Iniciar Sesión', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                   Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: config.primaryColor),
                  foregroundColor: config.primaryColor,
                ),
                child: const Text('Registrarse', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
