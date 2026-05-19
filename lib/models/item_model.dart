import 'dart:typed_data';

class ItemModel {
  const ItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.purchasePrice,
    required this.currentMarketValue,
    required this.purchaseDate,
    required this.imageUrl,
    required this.priceHistory,
    this.userId,
    this.condition = 'Used',
    this.notes,
    this.imagePath,
    this.imageBytes,
    this.source = 'Seed',
    this.sourceDetail,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? userId;
  final String name;
  final String category;
  final String condition;
  final String? notes;
  final double purchasePrice;
  final double currentMarketValue;
  final DateTime purchaseDate;
  final String imageUrl;
  final String? imagePath;
  final List<double> priceHistory;
  final Uint8List? imageBytes;
  final String source;
  final String? sourceDetail;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  double get appreciationAmount => currentMarketValue - purchasePrice;

  double get appreciationPercent {
    if (purchasePrice == 0) {
      return 0;
    }

    return (appreciationAmount / purchasePrice) * 100;
  }

  bool get isAppreciating => appreciationAmount >= 0;

  factory ItemModel.fromSupabase(
    Map<String, dynamic> json, {
    String? signedImageUrl,
  }) {
    return ItemModel(
      id: _asString(json['id']),
      userId: _nullableString(json['user_id']),
      name: _asString(json['name'], fallback: 'Untitled item'),
      category: _asString(json['category'], fallback: 'Imported'),
      condition: _asString(json['condition'], fallback: 'Used'),
      notes: _nullableString(json['notes']),
      purchasePrice: _asDouble(json['purchase_price']),
      currentMarketValue: _asDouble(json['current_market_value']),
      purchaseDate: _asDate(json['purchase_date']) ?? DateTime.now(),
      imageUrl: signedImageUrl ?? _asString(json['image_url']),
      imagePath: _nullableString(json['image_path']),
      priceHistory: _asPriceHistory(json['price_history']),
      source: _asString(json['source'], fallback: 'Manual'),
      sourceDetail: _nullableString(json['source_detail']),
      createdAt: _asDate(json['created_at']),
      updatedAt: _asDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toSupabase({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      if (userId != null) 'user_id': userId,
      'name': name,
      'category': category,
      'condition': condition,
      'notes': notes,
      'purchase_price': purchasePrice,
      'current_market_value': currentMarketValue,
      'purchase_date': _dateOnly(purchaseDate),
      'image_url': imagePath == null ? imageUrl : '',
      'image_path': imagePath,
      'price_history': priceHistory,
      'source': source,
      'source_detail': sourceDetail,
    };
  }

  ItemModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? category,
    String? condition,
    String? notes,
    double? purchasePrice,
    double? currentMarketValue,
    DateTime? purchaseDate,
    String? imageUrl,
    String? imagePath,
    List<double>? priceHistory,
    Uint8List? imageBytes,
    String? source,
    String? sourceDetail,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ItemModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      notes: notes ?? this.notes,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      currentMarketValue: currentMarketValue ?? this.currentMarketValue,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      imageUrl: imageUrl ?? this.imageUrl,
      imagePath: imagePath ?? this.imagePath,
      priceHistory: priceHistory ?? this.priceHistory,
      imageBytes: imageBytes ?? this.imageBytes,
      source: source ?? this.source,
      sourceDetail: sourceDetail ?? this.sourceDetail,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

String _asString(Object? value, {String fallback = ''}) {
  return value is String && value.isNotEmpty ? value : fallback;
}

String? _nullableString(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

double _asDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }

  if (value is String) {
    return double.tryParse(value) ?? 0;
  }

  return 0;
}

DateTime? _asDate(Object? value) {
  if (value is DateTime) {
    return value;
  }

  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }

  return null;
}

List<double> _asPriceHistory(Object? value) {
  if (value is List) {
    return value.map(_asDouble).toList(growable: false);
  }

  return const [];
}

String _dateOnly(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}
