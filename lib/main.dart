import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/config_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/welcome_screen.dart'; 
import 'screens/company_selection_screen.dart';
// import 'screens/home_screen.dart'; // Unused
import 'screens/client/client_home_screen.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/employee/employee_home_screen.dart';
import 'screens/admin/super_admin_home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkAuthStatus()),
        ChangeNotifierProvider(create: (_) => ConfigProvider()), // Don't fetch single config yet
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: Consumer2<AuthProvider, ConfigProvider>(
        builder: (context, auth, config, child) {
          
          // Restore company config if user is logged in and company not selected
          if (auth.isAuthenticated && auth.user?.companyId != null && config.selectedCompanyId == null) {
              // Defer this to avoid build conflicts? 
              // Better to filter "Authenticated but Config Not Loaded" state.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                 config.selectCompany(auth.user!.companyId!);
              });
          }

          return MaterialApp(
            title: config.appName, 
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: config.primaryColor), 
              useMaterial3: true,
            ),
            home: const AuthWrapper(),
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final config = Provider.of<ConfigProvider>(context);
    
    // 1. If not authenticated
    if (!auth.isAuthenticated) {
       // If no company selected, show selection screen
       if (config.selectedCompanyId == null) {
          return const CompanySelectionScreen();
       } 
       // If company selected, show Welcome (branding applied)
       return const WelcomeScreen();
    }

    // 2. If Authenticated
    
    // Super Admin?
    if (auth.user?.role == 'super_admin') {
      return const SuperAdminHomeScreen();
    }

    // Normal Roles (ensure company config is loaded)
    if (config.selectedCompanyId == null && auth.user?.companyId != null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator())); // Wait for listener in main to load config
    }
    
    // Use activeRole if available, otherwise fallback to primary role
    String? currentRole = auth.activeRole ?? auth.user?.role;

    if (currentRole == 'client') {
      return const ClientHomeScreen();
    }
    if (currentRole == 'admin') {
      return const AdminHomeScreen();
    }
    if (currentRole == 'user') {
      return const EmployeeHomeScreen();
    }
    return const ClientHomeScreen();
  }
}
