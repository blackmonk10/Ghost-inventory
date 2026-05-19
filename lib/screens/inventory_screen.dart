import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_dependencies.dart';
import '../models/item_model.dart';
import '../providers/inventory_provider.dart';
import '../theme.dart';
import '../widgets/import_sheet.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int _selectedCategory = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, inventory, _) {
        final categories = _categoriesFor(inventory.items);
        final selected =
            categories[_selectedCategory.clamp(0, categories.length - 1)];
        final items = inventory.items
            .where((item) {
              final matchesCategory =
                  selected == 'All' || item.category == selected;
              final matchesQuery =
                  _query.isEmpty ||
                  item.name.toLowerCase().contains(_query.toLowerCase()) ||
                  item.category.toLowerCase().contains(_query.toLowerCase());
              return matchesCategory && matchesQuery;
            })
            .toList(growable: false);

        return RefreshIndicator(
          color: AppTheme.primaryTeal,
          onRefresh: inventory.refreshValuations,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.white.withValues(alpha: 0.94),
                surfaceTintColor: Colors.white,
                title: const Text('Inventory'),
                actions: [
                  IconButton(
                    tooltip: 'Refresh values',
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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _CategoryChips(
                      categories: categories,
                      selectedIndex: _selectedCategory,
                      onSelected: (index) {
                        setState(() => _selectedCategory = index);
                      },
                    ),
                    const SizedBox(height: 8),
                    _SearchBar(
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: 18),
                    if (items.isEmpty)
                      const _EmptyInventory()
                    else
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _InventoryCard(item: item),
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

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;
          return ChoiceChip(
            label: Text(categories[index]),
            selected: selected,
            onSelected: (_) => onSelected(index),
            selectedColor: AppTheme.primaryTeal,
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppTheme.textSecondary,
              fontWeight: FontWeight.w700,
            ),
            side: const BorderSide(color: AppTheme.border),
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Search inventory...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.border),
        ),
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final inventory = context.read<InventoryProvider>();
    return Container(
      decoration: AppTheme.cardDecoration(radius: 14),
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ItemImage(item: item, size: 82),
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
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_horiz),
                          onSelected: (value) {
                            if (value == 'refresh') {
                              inventory.refreshItemValue(item);
                            } else if (value == 'edit') {
                              _openEditSheet(context, item);
                            } else if (value == 'delete') {
                              inventory.deleteItem(item);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'refresh',
                              child: Text('Refresh value'),
                            ),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.category} - ${item.condition}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.sourceDetail != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Estimated active listing value - ${item.sourceDetail}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: _ChangeBadge(item: item),
          ),
        ],
      ),
    );
  }
}

void _openEditSheet(BuildContext context, ItemModel item) {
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
      child: ImportSheet(item: item),
    ),
  );
}

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final positive = item.isAppreciating;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: positive
            ? AppTheme.softGreen.withValues(alpha: 0.28)
            : AppTheme.dangerSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${positive ? '+' : ''}${item.appreciationPercent.toStringAsFixed(1)}%',
        style: TextStyle(
          color: positive ? AppTheme.secondaryTeal : AppTheme.danger,
          fontSize: 11,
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
      borderRadius: BorderRadius.circular(12),
      child: imageBytes != null
          ? Image.memory(
              imageBytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : item.imageUrl.isEmpty
          ? _FallbackImage(size: size)
          : Image.network(
              item.imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _FallbackImage(size: size),
            ),
    );
  }
}

class _FallbackImage extends StatelessWidget {
  const _FallbackImage({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: AppTheme.softGreen.withValues(alpha: 0.2),
      child: const Icon(
        Icons.inventory_2_outlined,
        color: AppTheme.primaryTeal,
      ),
    );
  }
}

class _EmptyInventory extends StatelessWidget {
  const _EmptyInventory();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: const Text(
        'No items yet. Use the camera button to add your first item.',
        style: TextStyle(
          color: AppTheme.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

List<String> _categoriesFor(List<ItemModel> items) {
  final categories = items.map((item) => item.category).toSet().toList()
    ..sort();
  return ['All', ...categories];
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
