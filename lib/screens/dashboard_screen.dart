import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, inventory, _) {
        return RefreshIndicator(
          color: AppTheme.primaryTeal,
          onRefresh: inventory.refreshValuations,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverAppBar(
                backgroundColor: AppTheme.background,
                surfaceTintColor: AppTheme.background,
                pinned: true,
                title: Text('Ghost Inventory'),
                actions: [
                  Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: Icon(Icons.notifications_none_outlined),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate.fixed([
                    _NetWorthHeader(total: inventory.totalNetWorth),
                    const SizedBox(height: 22),
                    const _ImpactBanner(),
                    const SizedBox(height: 26),
                    _SectionHeader(
                      title: 'Peak Resale Watchlist',
                      actionLabel: '${inventory.peakResaleItems.length} ready',
                    ),
                    const SizedBox(height: 14),
                    _PeakWatchlist(items: inventory.peakResaleItems),
                    const SizedBox(height: 28),
                    const _SectionHeader(title: 'Digital Closet'),
                    const SizedBox(height: 14),
                    ...inventory.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _DigitalClosetCard(
                          item: item,
                          isPeak: inventory.isPeakResale(item),
                        ),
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

class _NetWorthHeader extends StatelessWidget {
  const _NetWorthHeader({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Total Net Worth',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _currency(total),
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 44,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Estimated resale value across your circular closet.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ImpactBanner extends StatelessWidget {
  const _ImpactBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.softGreen.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.softGreen.withValues(alpha: 0.65)),
      ),
      child: const Row(
        children: [
          Icon(Icons.eco_outlined, color: AppTheme.primaryTeal),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'You have prevented an estimated 24.6kg of CO2 by extending item lifecycles.',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel});

  final String title;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (actionLabel != null)
          Text(
            actionLabel!,
            style: const TextStyle(
              color: AppTheme.secondaryTeal,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
      ],
    );
  }
}

class _PeakWatchlist extends StatelessWidget {
  const _PeakWatchlist({required this.items});

  final List<ItemModel> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: AppTheme.cardDecoration(),
        child: const Text(
          'No items are above the peak resale threshold yet.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return SizedBox(
      height: 178,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _WatchlistCard(item: items[index]);
        },
      ),
    );
  }
}

class _WatchlistCard extends StatelessWidget {
  const _WatchlistCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 196,
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ItemImage(item: item, size: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            _currency(item.currentMarketValue),
            style: const TextStyle(
              color: AppTheme.primaryTeal,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const _PeakBadge(),
        ],
      ),
    );
  }
}

class _DigitalClosetCard extends StatelessWidget {
  const _DigitalClosetCard({required this.item, required this.isPeak});

  final ItemModel item;
  final bool isPeak;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (isPeak)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppTheme.primaryTeal,
              child: const Text(
                'PEAK RESALE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ItemImage(item: item, size: 76),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ),
                          if (isPeak) ...[
                            const SizedBox(width: 8),
                            _SellButton(item: item),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.category,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currency(item.currentMarketValue),
                                  style: const TextStyle(
                                    color: AppTheme.primaryTeal,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Paid ${_currency(item.purchasePrice)}',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _AppreciationLabel(item: item),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 44,
                        child: SparklineChart(
                          values: item.priceHistory,
                          positive: item.isAppreciating,
                        ),
                      ),
                    ],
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

class _SellButton extends StatelessWidget {
  const _SellButton({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () {},
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        minimumSize: const Size(58, 34),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: const Text('Sell', style: TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

class _AppreciationLabel extends StatelessWidget {
  const _AppreciationLabel({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final percent = item.appreciationPercent;
    final positive = item.isAppreciating;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: positive
            ? AppTheme.softGreen.withValues(alpha: 0.28)
            : AppTheme.dangerSurface,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '${positive ? '+' : ''}${percent.toStringAsFixed(1)}%',
        style: TextStyle(
          color: positive ? AppTheme.secondaryTeal : AppTheme.danger,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PeakBadge extends StatelessWidget {
  const _PeakBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryTeal,
        borderRadius: BorderRadius.circular(99),
      ),
      child: const Text(
        'Peak Resale',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ItemImage extends StatelessWidget {
  const _ItemImage({required this.item, required this.size});

  final ItemModel item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final imageBytes = item.imageBytes;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: imageBytes != null
          ? Image.memory(
              imageBytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : item.imageUrl.isEmpty
              ? _ImageFallback(size: size)
              : Image.network(
                  item.imageUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: size,
                      height: size,
                      color: AppTheme.softGreen.withValues(alpha: 0.1),
                      child: const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppTheme.primaryTeal,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (_, __, ___) => _ImageFallback(size: size),
                ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.softGreen.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            color: AppTheme.textSecondary,
            size: size * 0.4,
          ),
          SizedBox(height: size * 0.1),
          Text(
            'No photo',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: size * 0.15,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class SparklineChart extends StatelessWidget {
  const SparklineChart({
    required this.values,
    required this.positive,
    super.key,
  });

  final List<double> values;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(values: values, positive: positive),
      child: const SizedBox.expand(),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.positive});

  final List<double> values;
  final bool positive;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) {
      return;
    }

    final color = positive ? AppTheme.secondaryTeal : AppTheme.danger;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = math.max(maxValue - minValue, 1);
    final path = Path();

    for (var index = 0; index < values.length; index++) {
      final x = index / (values.length - 1) * size.width;
      final normalized = (values[index] - minValue) / range;
      final y = size.height - (normalized * size.height * 0.78) - 4;

      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.15), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.positive != positive;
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
