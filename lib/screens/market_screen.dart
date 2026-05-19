import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../theme.dart';

class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, inventory, _) {
        final items = inventory.items;
        final peakItems = inventory.peakResaleItems;

        return RefreshIndicator(
          color: AppTheme.primaryTeal,
          onRefresh: inventory.refreshValuations,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: AppTheme.background,
                surfaceTintColor: AppTheme.background,
                title: const Text('Market'),
                actions: [
                  IconButton(
                    tooltip: 'Refresh eBay estimates',
                    onPressed: inventory.isRefreshing
                        ? null
                        : inventory.refreshValuations,
                    icon: inventory.isRefreshing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const Text(
                      'Estimated active listing value',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Values are estimated from comparable active eBay listings, not sold comps.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _MarketSummary(
                      totalValue: inventory.totalNetWorth,
                      itemCount: items.length,
                      peakCount: peakItems.length,
                    ),
                    if (inventory.lastImportError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        inventory.lastImportError!,
                        style: const TextStyle(
                          color: AppTheme.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _MarketItem(item: item),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MarketSummary extends StatelessWidget {
  const _MarketSummary({
    required this.totalValue,
    required this.itemCount,
    required this.peakCount,
  });

  final double totalValue;
  final int itemCount;
  final int peakCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Row(
        children: [
          const Icon(Icons.trending_up, color: AppTheme.secondaryTeal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _currency(totalValue),
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$itemCount items tracked - $peakCount at peak resale',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketItem extends StatelessWidget {
  const _MarketItem({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final inventory = context.read<InventoryProvider>();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.sourceDetail ?? 'No active-listing refresh yet',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _currency(item.currentMarketValue),
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              TextButton(
                onPressed: inventory.isRefreshing
                    ? null
                    : () => inventory.refreshItemValue(item),
                child: const Text('Refresh'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _currency(double value) {
  final whole = value.round().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < whole.length; i++) {
    final reverseIndex = whole.length - i;
    buffer.write(whole[i]);

    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write(',');
    }
  }

  return '\$$buffer.00';
}
