import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';
import '../services/integration_exception.dart';
import '../services/pricing_service.dart';

class ItemInput {
  const ItemInput({
    required this.name,
    required this.category,
    required this.condition,
    required this.purchasePrice,
    required this.currentMarketValue,
    required this.purchaseDate,
    this.notes,
    this.imageBytes,
    this.imageFileName,
  });

  final String name;
  final String category;
  final String condition;
  final double purchasePrice;
  final double currentMarketValue;
  final DateTime purchaseDate;
  final String? notes;
  final Uint8List? imageBytes;
  final String? imageFileName;
}

abstract class InventoryRepository {
  Stream<List<ItemModel>> watchItems();

  Future<ItemModel> addItem(ItemInput input);

  Future<ItemModel> updateItem(ItemModel item);

  Future<void> deleteItem(String itemId);

  Future<String> uploadItemImage(
    String itemId,
    Uint8List imageBytes,
    String fileName,
  );

  Future<ItemModel> refreshItemValue(String itemId);
}

class SupabaseInventoryRepository implements InventoryRepository {
  const SupabaseInventoryRepository({
    required SupabaseClient client,
    required PricingService pricingService,
    required String userId,
  }) : _client = client,
       _pricingService = pricingService,
       _userId = userId;

  static const _itemsTable = 'items';
  static const _imagesBucket = 'item-images';

  final SupabaseClient _client;
  final PricingService _pricingService;
  final String _userId;

  @override
  Stream<List<ItemModel>> watchItems() {
    return _client
        .from(_itemsTable)
        .stream(primaryKey: ['id'])
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .asyncMap(_hydrateRows);
  }

  @override
  Future<ItemModel> addItem(ItemInput input) async {
    final values = {
      'user_id': _userId,
      'name': input.name.trim(),
      'category': input.category.trim(),
      'condition': input.condition.trim(),
      'notes': _emptyToNull(input.notes),
      'purchase_price': input.purchasePrice,
      'current_market_value': input.currentMarketValue,
      'purchase_date': _dateOnly(input.purchaseDate),
      'image_url': '',
      'price_history': [input.currentMarketValue],
      'source': 'Manual',
      'source_detail': null,
    };

    try {
      var row = await _client
          .from(_itemsTable)
          .insert(values)
          .select()
          .single();
      final imageBytes = input.imageBytes;

      if (imageBytes != null && imageBytes.isNotEmpty) {
        final imagePath = await uploadItemImage(
          row['id'] as String,
          imageBytes,
          input.imageFileName ?? 'item.jpg',
        );
        row = await _client
            .from(_itemsTable)
            .update({'image_path': imagePath})
            .eq('id', row['id'])
            .select()
            .single();
      }

      return _hydrateRow(row);
    } on PostgrestException catch (error) {
      throw IntegrationException(error.message);
    } on StorageException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<ItemModel> updateItem(ItemModel item) async {
    try {
      var imagePath = item.imagePath;
      final imageBytes = item.imageBytes;
      if (imageBytes != null && imageBytes.isNotEmpty) {
        imagePath = await uploadItemImage(item.id, imageBytes, 'item.jpg');
      }

      final row = await _client
          .from(_itemsTable)
          .update(
            item
                .copyWith(
                  imagePath: imagePath,
                  imageUrl: imagePath == null ? item.imageUrl : '',
                )
                .toSupabase(includeId: false),
          )
          .eq('id', item.id)
          .eq('user_id', _userId)
          .select()
          .single();

      return _hydrateRow(row);
    } on PostgrestException catch (error) {
      throw IntegrationException(error.message);
    } on StorageException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<void> deleteItem(String itemId) async {
    try {
      final rows = await _client
          .from(_itemsTable)
          .select('image_path')
          .eq('id', itemId)
          .eq('user_id', _userId);
      final imagePath = rows.isNotEmpty
          ? rows.first['image_path'] as String?
          : null;

      await _client
          .from(_itemsTable)
          .delete()
          .eq('id', itemId)
          .eq('user_id', _userId);

      if (imagePath != null && imagePath.isNotEmpty) {
        await _client.storage.from(_imagesBucket).remove([imagePath]);
      }
    } on PostgrestException catch (error) {
      throw IntegrationException(error.message);
    } on StorageException catch (error) {
      throw IntegrationException(error.message);
    }
  }

  @override
  Future<String> uploadItemImage(
    String itemId,
    Uint8List imageBytes,
    String fileName,
  ) async {
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path =
        '$_userId/$itemId/${DateTime.now().microsecondsSinceEpoch}-$safeName';

    developer.log('📸 Uploading image: $path (${imageBytes.length} bytes)');
    
    try {
      final result = await _client.storage
          .from(_imagesBucket)
          .uploadBinary(
            path,
            imageBytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentTypeFor(fileName),
              cacheControl: '3600',
            ),
          );
      
      developer.log('✅ Upload success: $result');
      return result;
    } catch (e) {
      developer.log('❌ Upload failed: $e');
      rethrow;
    }
  }

  @override
  Future<ItemModel> refreshItemValue(String itemId) async {
    final item = await _fetchItem(itemId);
    await _pricingService.estimateMarketValue(
      itemId: item.id,
      name: item.name,
      category: item.category,
      condition: item.condition,
    );
    return _fetchItem(itemId);
  }

  Future<ItemModel> _fetchItem(String itemId) async {
    final row = await _client
        .from(_itemsTable)
        .select()
        .eq('id', itemId)
        .eq('user_id', _userId)
        .single();

    return _hydrateRow(row);
  }

  Future<List<ItemModel>> _hydrateRows(List<Map<String, dynamic>> rows) async {
    return Future.wait(rows.map(_hydrateRow));
  }

  Future<ItemModel> _hydrateRow(Map<String, dynamic> row) async {
    final imagePath = row['image_path'];
    String? signedUrl;

    if (imagePath is String && imagePath.isNotEmpty) {
      developer.log('🔗 Generating signed URL for: $imagePath');
      try {
        signedUrl = await _client.storage
            .from(_imagesBucket)
            .createSignedUrl(imagePath, 3600);
        developer.log('✅ Signed URL generated');
      } catch (e) {
        developer.log('⚠️  Signed URL failed, trying public URL: $e');
        // If signed URL fails, try public URL as fallback
        try {
          signedUrl = _client.storage
              .from(_imagesBucket)
              .getPublicUrl(imagePath);
          developer.log('✅ Public URL generated');
        } catch (e) {
          developer.log('❌ Public URL also failed: $e');
          signedUrl = null;
        }
      }
    }

    return ItemModel.fromSupabase(row, signedImageUrl: signedUrl);
  }
}

class LocalInventoryRepository implements InventoryRepository {
  LocalInventoryRepository({
    required List<ItemModel> initialItems,
    required PricingService pricingService,
    required String userId,
  }) : _items = initialItems
           .map((item) => item.copyWith(userId: userId))
           .toList(growable: true),
       _pricingService = pricingService,
       _userId = userId;

  final PricingService _pricingService;
  final String _userId;
  final StreamController<List<ItemModel>> _controller =
      StreamController<List<ItemModel>>.broadcast();
  final List<ItemModel> _items;

  @override
  Stream<List<ItemModel>> watchItems() {
    return Stream<List<ItemModel>>.multi((controller) {
      controller.add(List.unmodifiable(_items));
      final subscription = _controller.stream.listen(controller.add);
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<ItemModel> addItem(ItemInput input) async {
    final item = ItemModel(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      userId: _userId,
      name: input.name.trim(),
      category: input.category.trim(),
      condition: input.condition.trim(),
      notes: _emptyToNull(input.notes),
      purchasePrice: input.purchasePrice,
      currentMarketValue: input.currentMarketValue,
      purchaseDate: input.purchaseDate,
      imageUrl: '',
      imageBytes: input.imageBytes,
      priceHistory: [input.currentMarketValue],
      source: 'Manual',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _items.insert(0, item);
    _emit();
    return item;
  }

  @override
  Future<ItemModel> updateItem(ItemModel item) async {
    final index = _items.indexWhere((candidate) => candidate.id == item.id);
    if (index == -1) {
      throw const IntegrationException('Item was not found.');
    }

    var imagePath = item.imagePath;
    if (item.imageBytes != null) {
      imagePath = await uploadItemImage(item.id, item.imageBytes!, 'item.jpg');
    }

    final updated = item.copyWith(
      imagePath: imagePath,
      updatedAt: DateTime.now(),
    );
    _items[index] = updated;
    _emit();
    return updated;
  }

  @override
  Future<void> deleteItem(String itemId) async {
    _items.removeWhere((item) => item.id == itemId);
    _emit();
  }

  @override
  Future<String> uploadItemImage(
    String itemId,
    Uint8List imageBytes,
    String fileName,
  ) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      throw const IntegrationException('Item was not found.');
    }

    final path = 'local/$itemId/$fileName';
    _items[index] = _items[index].copyWith(
      imageBytes: imageBytes,
      imagePath: path,
      updatedAt: DateTime.now(),
    );
    _emit();
    return path;
  }

  @override
  Future<ItemModel> refreshItemValue(String itemId) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      throw const IntegrationException('Item was not found.');
    }

    final item = _items[index];
    final estimate = await _pricingService.estimateMarketValue(
      itemId: item.id,
      name: item.name,
      category: item.category,
      condition: item.condition,
    );
    final updated = item.copyWith(
      currentMarketValue: estimate.estimatedValue,
      priceHistory: [...item.priceHistory, estimate.estimatedValue],
      source: estimate.source,
      sourceDetail:
          '${estimate.sampleCount} active listings (${estimate.currency})',
      updatedAt: estimate.checkedAt,
    );
    _items[index] = updated;
    _emit();
    return updated;
  }

  void _emit() {
    _controller.add(List.unmodifiable(_items));
  }
}

String? _emptyToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String _dateOnly(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String _contentTypeFor(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) {
    return 'image/png';
  }

  if (lower.endsWith('.webp')) {
    return 'image/webp';
  }

  return 'image/jpeg';
}
