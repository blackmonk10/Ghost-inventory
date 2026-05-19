import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_dependencies.dart';
import '../providers/inventory_provider.dart';
import '../theme.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/import_sheet.dart';
import 'dashboard_screen.dart';
import 'inventory_screen.dart';
import 'market_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const _screens = [
    DashboardScreen(),
    InventoryScreen(),
    MarketScreen(),
    ProfileScreen(),
  ];

  void _showImportSheet() {
    final dependencies = context.read<AppDependencies>();
    final inventory = context.read<InventoryProvider>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => MultiProvider(
        providers: [
          Provider<AppDependencies>.value(value: dependencies),
          ChangeNotifierProvider<InventoryProvider>.value(value: inventory),
        ],
        child: const ImportSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: VaultBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        onScanTap: _showImportSheet,
      ),
    );
  }
}
