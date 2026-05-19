import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/item_model.dart';
import '../repositories/inventory_repository.dart';
import '../services/integration_exception.dart';
import '../services/valuation_service.dart';

class InventoryProvider extends ChangeNotifier {
  InventoryProvider({required InventoryRepository repository})
      : _repository = repository {
    _subscription = _repository.watchItems().listen(
      (items) {
        _items = items;
        _lastImportError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _lastImportError = _errorMessage(error);
        notifyListeners();
      },
    );
  }

  final InventoryRepository _repository;
  late final StreamSubscription<List<ItemModel>> _subscription;

  List<ItemModel> _items = const [];
  bool _isRefreshing = false;
  bool _isImporting = false;
  String? _lastImportError;

  List<ItemModel> get items => List.unmodifiable(_items);

  bool get isRefreshing => _isRefreshing;

  bool get isImporting => _isImporting;

  String? get lastImportError => _lastImportError;

  double get totalNetWorth {
    return _items.fold<double>(
      0,
      (total, item) => total + item.currentMarketValue,
    );
  }

  List<ItemModel> get peakResaleItems {
    return _items.where(isPeakResale).toList(growable: false);
  }

  bool isPeakResale(ItemModel item) {
    return item.currentMarketValue >
        item.purchasePrice * ValuationService.peakResaleMultiplier;
  }

  /// Refreshes all items. Handles individual item errors (like eBay auth)
  /// internally so the loop can continue and the UI doesn't crash.
  Future<void> refreshValuations() async {
    if (_isRefreshing) {
      return;
    }

    _isRefreshing = true;
    _lastImportError = null;
    notifyListeners();

    try {
      final itemsToRefresh = List<ItemModel>.from(_items);
      for (final item in itemsToRefresh) {
        try {
          final updated = await _repository.refreshItemValue(item.id);
          _replaceItem(updated);
        } catch (itemError) {
          // Catch eBay/Auth errors for specific items so the loop continues
          debugPrint('Failed to refresh item ${item.id}: $itemError');
          _lastImportError = _errorMessage(itemError);
          // We don't rethrow here so the RefreshIndicator can finish normally
        }
      }
    } catch (error) {
      _lastImportError = _errorMessage(error);
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// Refreshes a single item. Returns the original item if refresh fails.
  Future<ItemModel> refreshItemValue(ItemModel item) async {
    if (_isRefreshing) {
      return item; // Return original if already busy
    }

    _isRefreshing = true;
    _lastImportError = null;
    notifyListeners();

    try {
      final updated = await _repository.refreshItemValue(item.id);
      _replaceItem(updated);
      return updated;
    } catch (error) {
      _lastImportError = _errorMessage(error);
      return item; // Return original item on failure instead of crashing
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<ItemModel> addItem(ItemInput input) async {
    _startImport();

    try {
      final item = await _repository.addItem(input);
      _items = [item, ..._items.where((candidate) => candidate.id != item.id)];
      _lastImportError = null;
      return item;
    } catch (error) {
      _lastImportError = _errorMessage(error);
      rethrow;
    } finally {
      _finishImport();
    }
  }

  Future<ItemModel> updateItem(ItemModel item) async {
    _startImport();

    try {
      final updated = await _repository.updateItem(item);
      _replaceItem(updated);
      _lastImportError = null;
      return updated;
    } catch (error) {
      _lastImportError = _errorMessage(error);
      rethrow;
    } finally {
      _finishImport();
    }
  }

  Future<ItemModel> updateItemFromInput(ItemModel original, ItemInput input) {
    return updateItem(
      original.copyWith(
        name: input.name.trim(),
        category: input.category.trim(),
        condition: input.condition.trim(),
        notes: input.notes?.trim(),
        purchasePrice: input.purchasePrice,
        currentMarketValue: input.currentMarketValue,
        purchaseDate: input.purchaseDate,
        imageBytes: input.imageBytes,
        source: original.source == 'Seed' ? 'Manual' : original.source,
      ),
    );
  }

  Future<void> deleteItem(ItemModel item) async {
    _startImport();

    try {
      await _repository.deleteItem(item.id);
      _items = _items
          .where((candidate) => candidate.id != item.id)
          .toList(growable: false);
      _lastImportError = null;
    } catch (error) {
      _lastImportError = _errorMessage(error);
      rethrow;
    } finally {
      _finishImport();
    }
  }

  Future<PhotoImportResult> importPhoto(Uint8List imageBytes) async {
    final item = await addItem(
      ItemInput(
        name: 'Photo item',
        category: 'Imported',
        condition: 'Used',
        purchasePrice: 0,
        currentMarketValue: 0,
        purchaseDate: DateTime.now(),
        imageBytes: imageBytes,
        imageFileName: 'photo-item.jpg',
      ),
    );

    return PhotoImportResult(item: item);
  }

  void _startImport() {
    if (_isImporting) {
      throw const IntegrationException('Another import is already running.');
    }

    _isImporting = true;
    _lastImportError = null;
    notifyListeners();
  }

  void _finishImport() {
    _isImporting = false;
    notifyListeners();
  }

  void _replaceItem(ItemModel updated) {
    _items = _items
        .map((item) => item.id == updated.id ? updated : item)
        .toList(growable: false);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class PhotoImportResult {
  const PhotoImportResult({required this.item});

  final ItemModel item;
}

String _errorMessage(Object error) {
  if (error is IntegrationException) {
    return error.message;
  }

  return error.toString();
}