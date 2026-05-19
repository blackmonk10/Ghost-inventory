import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_dependencies.dart';
import 'services/app_config.dart';
import 'services/auth_service.dart';
import 'theme.dart';
import 'widgets/auth_gate.dart';
import 'widgets/phone_viewport.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Debug: Print config on startup
  AppConfig.debugPrintConfig();

  final dependencies = AppConfig.isSupabaseConfigured
      ? AppDependencies.supabase(
          (await Supabase.initialize(
            url: AppConfig.supabaseUrl,
            anonKey: AppConfig.supabasePublishableKey,
          )).client,
        )
      : AppDependencies.unconfigured();

  runApp(GhostInventoryApp(dependencies: dependencies));
}

class GhostInventoryApp extends StatelessWidget {
  const GhostInventoryApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  @override
  Widget build(BuildContext context) {
    final appDependencies = dependencies ?? AppDependencies.unconfigured();

    return MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: appDependencies),
        Provider<AuthService>.value(value: appDependencies.authService),
      ],
      child: MaterialApp(
        title: 'Ghost Inventory',
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          return PhoneViewport(child: child ?? const SizedBox.shrink());
        },
        home: AuthGate(dependencies: appDependencies),
      ),
    );
  }
}

typedef VaultSyncApp = GhostInventoryApp;
