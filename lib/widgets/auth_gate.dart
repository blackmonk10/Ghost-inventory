import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_dependencies.dart';
import '../providers/inventory_provider.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../services/auth_service.dart';
import '../theme.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    if (dependencies.requiresConfiguration) {
      return const ConfigurationScreen();
    }

    return StreamProvider<AppUser?>.value(
      value: dependencies.authService.authStateChanges,
      initialData: dependencies.authService.currentUser,
      child: Consumer<AppUser?>(
        builder: (context, user, _) {
          if (user == null) {
            return const LoginScreen();
          }

          return ChangeNotifierProvider(
            key: ValueKey(user.id),
            create: (_) => InventoryProvider(
              repository: dependencies.inventoryRepositoryFor(user),
            ),
            child: const MainShell(),
          );
        },
      ),
    );
  }
}

class ConfigurationScreen extends StatelessWidget {
  const ConfigurationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.dangerSurface,
                border: Border.all(
                  color: AppTheme.danger.withValues(alpha: 0.24),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_outlined, color: AppTheme.danger),
                  SizedBox(height: 14),
                  Text(
                    'Supabase configuration required',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Start the app with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY dart-defines to use real auth and inventory data.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
