import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_inventory/models/item_model.dart';
import 'package:ghost_inventory/providers/inventory_provider.dart';
import 'package:ghost_inventory/repositories/inventory_repository.dart';
import 'package:ghost_inventory/services/pricing_math.dart';
import 'package:ghost_inventory/services/pricing_service.dart';

void main() {
  test('serializes ItemModel to and from Supabase rows', () {
    final item = ItemModel(
      id: 'item-1',
      userId: 'user-1',
      name: 'Air Jordan 1',
      category: 'Sneakers',
      condition: 'New',
      notes: 'Box included',
      purchasePrice: 190,
      currentMarketValue: 1250,
      purchaseDate: DateTime(2024, 1, 2),
      imageUrl: '',
      imagePath: 'user-1/item-1/photo.jpg',
      priceHistory: const [190, 1250],
      source: 'Manual',
      sourceDetail: 'seed',
    );

    final row = item.toSupabase();
    final parsed = ItemModel.fromSupabase(row);

    expect(parsed.id, item.id);
    expect(parsed.userId, item.userId);
    expect(parsed.condition, 'New');
    expect(parsed.notes, 'Box included');
    expect(parsed.purchasePrice, 190);
    expect(parsed.priceHistory, [190, 1250]);
  });

  test('median calculation ignores obvious outliers', () {
    final estimate = PricingMath.medianWithoutOutliers([
      90,
      100,
      105,
      110,
      10000,
    ]);

    expect(estimate, 102.5);
  });

  test('adds an item and keeps it after valuation refresh', () async {
    final provider = InventoryProvider(
      repository: LocalInventoryRepository(
        initialItems: const [],
        pricingService: const _FakePricingService(),
        userId: 'user-1',
      ),
    );
    addTearDown(provider.dispose);

    await provider.addItem(
      ItemInput(
        name: 'Air Jordan 1',
        category: 'Sneakers',
        condition: 'New',
        purchasePrice: 190,
        currentMarketValue: 220,
        purchaseDate: DateTime(2025, 1, 4),
        imageBytes: Uint8List.fromList(const [1, 2, 3]),
      ),
    );
    await provider.refreshValuations();

    final importedItem = provider.items.first;
    expect(importedItem.name, 'Air Jordan 1');
    expect(importedItem.category, 'Sneakers');
    expect(importedItem.currentMarketValue, 250);
    expect(importedItem.imageBytes, isNotNull);
  });

  test('deletes items from the repository-backed provider', () async {
    final provider = InventoryProvider(
      repository: LocalInventoryRepository(
        initialItems: const [],
        pricingService: const _FakePricingService(),
        userId: 'user-1',
      ),
    );
    addTearDown(provider.dispose);

    final item = await provider.addItem(
      ItemInput(
        name: 'MacBook Pro',
        category: 'Electronics',
        condition: 'Used',
        purchasePrice: 1599,
        currentMarketValue: 1200,
        purchaseDate: DateTime(2025, 1, 4),
      ),
    );

    await provider.deleteItem(item);

    expect(provider.items, isEmpty);
  });

  test('edits items through the repository-backed provider', () async {
    final provider = InventoryProvider(
      repository: LocalInventoryRepository(
        initialItems: const [],
        pricingService: const _FakePricingService(),
        userId: 'user-1',
      ),
    );
    addTearDown(provider.dispose);

    final item = await provider.addItem(
      ItemInput(
        name: 'MacBook Pro',
        category: 'Electronics',
        condition: 'Used',
        purchasePrice: 1599,
        currentMarketValue: 1200,
        purchaseDate: DateTime(2025, 1, 4),
      ),
    );

    await provider.updateItemFromInput(
      item,
      ItemInput(
        name: 'MacBook Pro M3',
        category: 'Computers',
        condition: 'Like new',
        purchasePrice: 1599,
        currentMarketValue: 1300,
        purchaseDate: DateTime(2025, 1, 4),
        notes: 'Box included',
      ),
    );

    expect(provider.items.single.name, 'MacBook Pro M3');
    expect(provider.items.single.category, 'Computers');
    expect(provider.items.single.currentMarketValue, 1300);
    expect(provider.items.single.notes, 'Box included');
  });

  test(
    'reloading a provider receives items from the repository stream',
    () async {
      final repository = LocalInventoryRepository(
        initialItems: const [],
        pricingService: const _FakePricingService(),
        userId: 'user-1',
      );
      final firstProvider = InventoryProvider(repository: repository);
      await firstProvider.addItem(
        ItemInput(
          name: 'Sony WH-1000XM5',
          category: 'Audio',
          condition: 'Used',
          purchasePrice: 399,
          currentMarketValue: 280,
          purchaseDate: DateTime(2025, 1, 4),
        ),
      );
      firstProvider.dispose();

      final reloadedProvider = InventoryProvider(repository: repository);
      addTearDown(reloadedProvider.dispose);
      await Future<void>.delayed(Duration.zero);

      expect(reloadedProvider.items.single.name, 'Sony WH-1000XM5');
    },
  );
}

class _FakePricingService implements PricingService {
  const _FakePricingService();

  @override
  Future<MarketEstimate> estimateMarketValue({
    required String itemId,
    required String name,
    required String category,
    required String condition,
  }) async {
    return MarketEstimate(
      estimatedValue: 250,
      currency: 'USD',
      sampleCount: 3,
      source: 'Fake eBay active listings',
      checkedAt: DateTime(2026, 5, 3),
    );
  }
}
