import '../models/item_model.dart';

class ValuationService {
  const ValuationService();

  static const double peakResaleMultiplier = 1.2;

  List<ItemModel> get initialItems => List.unmodifiable(_seedItems);

  bool isPeakResale(ItemModel item) {
    return item.currentMarketValue > item.purchasePrice * peakResaleMultiplier;
  }

  Future<List<ItemModel>> fetchLatestPrices([List<ItemModel>? items]) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    return (items ?? _seedItems)
        .map((item) {
          final adjustment = _mockMarketAdjustments[item.id] ?? 1;
          final latestValue = item.currentMarketValue * adjustment;

          return item.copyWith(
            currentMarketValue: latestValue,
            priceHistory: [...item.priceHistory, latestValue],
          );
        })
        .toList(growable: false);
  }
}

const Map<String, double> _mockMarketAdjustments = {
  'item-jordan-1': 1.0,
  'item-macbook-m3': 1.02,
  'item-sony-xm5': 0.99,
  'item-rtx-4080': 1.01,
  'item-patagonia-shell': 1.04,
};

final List<ItemModel> _seedItems = [
  ItemModel(
    id: 'item-jordan-1',
    name: 'Air Jordan 1 Chicago',
    category: 'Sneakers',
    purchasePrice: 190,
    currentMarketValue: 1250,
    purchaseDate: DateTime(2021, 9, 22),
    imageUrl:
        'https://images.unsplash.com/photo-1556906781-9a412961c28c?auto=format&fit=crop&w=420&q=80',
    priceHistory: const [190, 260, 410, 690, 820, 980, 1135, 1250],
  ),
  ItemModel(
    id: 'item-macbook-m3',
    name: 'MacBook Pro 14" (M3)',
    category: 'Electronics',
    purchasePrice: 1599,
    currentMarketValue: 1150,
    purchaseDate: DateTime(2024, 2, 14),
    imageUrl:
        'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?auto=format&fit=crop&w=420&q=80',
    priceHistory: const [1599, 1500, 1390, 1320, 1260, 1195, 1150],
  ),
  ItemModel(
    id: 'item-sony-xm5',
    name: 'Sony WH-1000XM5',
    category: 'Audio',
    purchasePrice: 399,
    currentMarketValue: 320,
    purchaseDate: DateTime(2023, 11, 6),
    imageUrl:
        'https://images.unsplash.com/photo-1618366712010-f4ae9c647dcb?auto=format&fit=crop&w=420&q=80',
    priceHistory: const [399, 370, 355, 342, 330, 325, 320],
  ),
  ItemModel(
    id: 'item-rtx-4080',
    name: 'RTX 4080 Graphics Card',
    category: 'Electronics',
    purchasePrice: 1199,
    currentMarketValue: 980,
    purchaseDate: DateTime(2023, 1, 20),
    imageUrl:
        'https://images.unsplash.com/photo-1591488320449-011701bb6704?auto=format&fit=crop&w=420&q=80',
    priceHistory: const [1199, 1160, 1090, 1020, 960, 970, 980],
  ),
  ItemModel(
    id: 'item-patagonia-shell',
    name: 'Patagonia Storm10 Shell',
    category: 'Apparel',
    purchasePrice: 329,
    currentMarketValue: 438,
    purchaseDate: DateTime(2022, 4, 8),
    imageUrl:
        'https://images.unsplash.com/photo-1548883354-94bcfe321cbb?auto=format&fit=crop&w=420&q=80',
    priceHistory: const [329, 340, 362, 388, 410, 428, 438],
  ),
];
