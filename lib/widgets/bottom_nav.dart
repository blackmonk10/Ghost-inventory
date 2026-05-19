import 'package:flutter/material.dart';

import '../theme.dart';

class VaultBottomNav extends StatelessWidget {
  const VaultBottomNav({
    required this.currentIndex,
    required this.onTap,
    this.onScanTap,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onScanTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppTheme.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              index: 0,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _NavItem(
              icon: Icons.inventory_2_outlined,
              label: 'Items',
              index: 1,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _ScanNavItem(onPressed: onScanTap),
            _NavItem(
              icon: Icons.trending_up_outlined,
              label: 'Market',
              index: 2,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _NavItem(
              icon: Icons.person_outlined,
              label: 'Profile',
              index: 3,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanNavItem extends StatelessWidget {
  const _ScanNavItem({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Material(
          color: AppTheme.primaryTeal,
          elevation: 8,
          shadowColor: AppTheme.primaryTeal.withValues(alpha: 0.32),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const SizedBox(
              width: 50,
              height: 50,
              child: Icon(Icons.photo_camera_outlined, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int index;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = currentIndex == index;
    final color = isActive ? AppTheme.primaryTeal : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            FittedBox(
              child: Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VaultFAB extends StatelessWidget {
  const VaultFAB({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'scan-receipt-item',
      onPressed: onPressed,
      backgroundColor: AppTheme.primaryTeal,
      elevation: 10,
      shape: const CircleBorder(),
      child: const Icon(Icons.photo_camera_outlined, color: Colors.white),
    );
  }
}
