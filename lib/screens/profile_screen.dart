import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import 'security.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppUser?>();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppTheme.softGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppTheme.primaryTeal,
                  size: 34,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.label ?? 'Ghost Inventory',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'Local demo mode',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          _ProfileTile(
            icon: Icons.receipt_long_outlined,
            title: 'Linked receipts',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.softGreen.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'ACTIVE',
                style: TextStyle(
                  color: AppTheme.primaryTeal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          _ProfileTile(
            icon: Icons.security_outlined,
            title: 'Security',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SecurityScreen()),
              );
            },
          ),
          const _ProfileTile(
            icon: Icons.eco_outlined,
            title: 'Sustainability Impact',
          ),
          _ProfileTile(
            icon: Icons.logout,
            title: 'Sign out',
            color: AppTheme.danger,
            onTap: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.color = AppTheme.textPrimary,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(radius: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: color == AppTheme.danger
                      ? color
                      : AppTheme.primaryTeal,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                trailing ??
                    const Icon(
                      Icons.chevron_right,
                      color: AppTheme.textSecondary,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
