import 'package:flutter/material.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';

void main() {
  runApp(const BikePathApp());
}

class BikePathApp extends StatefulWidget {
  const BikePathApp({super.key, this.authProvider});

  final AuthProvider? authProvider;

  @override
  State<BikePathApp> createState() => _BikePathAppState();
}

class _BikePathAppState extends State<BikePathApp> {
  late final AuthProvider _authProvider;
  late final bool _ownsProvider;

  @override
  void initState() {
    super.initState();
    _ownsProvider = widget.authProvider == null;
    _authProvider = widget.authProvider ?? AuthProvider();
    if (!_authProvider.initialized) {
      _authProvider.init();
    }
  }

  @override
  void dispose() {
    if (_ownsProvider) {
      _authProvider.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      provider: _authProvider,
      child: AnimatedBuilder(
        animation: _authProvider,
        builder: (context, _) {
          Widget home;
          if (!_authProvider.initialized) {
            home = const Scaffold(
              backgroundColor: AppColors.neutral50,
              body: Center(child: CircularProgressIndicator()),
            );
          } else if (_authProvider.isAuthenticated) {
            home = const MainShell();
          } else {
            home = const LoginScreen();
          }

          return MaterialApp(
            title: 'BikePath',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: home,
          );
        },
      ),
    );
  }
}
