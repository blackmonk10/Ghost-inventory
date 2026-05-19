import 'package:supabase_flutter/supabase_flutter.dart';

import 'integration_exception.dart';
import 'pricing_math.dart';

class MarketEstimate {
  const MarketEstimate({
    required this.estimatedValue,
    required this.currency,
    required this.sampleCount,
    required this.source,
    required this.checkedAt,
  });

  final double estimatedValue;
  final String currency;
  final int sampleCount;
  final String source;
  final DateTime checkedAt;

  factory MarketEstimate.fromJson(Map<String, dynamic> json) {
    return MarketEstimate(
      estimatedValue: _asDouble(json['estimatedValue']),
      currency: _asString(json['currency'], fallback: 'USD'),
      sampleCount: _asInt(json['sampleCount']),
      source: _asString(json['source'], fallback: 'eBay Browse'),
      checkedAt:
          DateTime.tryParse(_asString(json['checkedAt'])) ?? DateTime.now(),
    );
  }
}

abstract class PricingService {
  Future<MarketEstimate> estimateMarketValue({
    required String itemId,
    required String name,
    required String category,
    required String condition,
  });
}

class SupabasePricingService implements PricingService {
  const SupabasePricingService(this._client);

  final SupabaseClient _client;

  @override
  Future<MarketEstimate> estimateMarketValue({
    required String itemId,
    required String name,
    required String category,
    required String condition,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'estimate-market-value',
        body: {
          'itemId': itemId,
          'name': name,
          'category': category,
          'condition': condition,
        },
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const IntegrationException('Pricing returned an invalid result.');
      }

      return MarketEstimate.fromJson(data);
    } on FunctionException catch (error) {
      throw IntegrationException(_functionMessage(error));
    }
  }
}

class DemoPricingService implements PricingService {
  const DemoPricingService();

  @override
  Future<MarketEstimate> estimateMarketValue({
    required String itemId,
    required String name,
    required String category,
    required String condition,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final prices = [100.0, 92.0, 108.0, 114.0, 98.0];
    final estimate = PricingMath.medianWithoutOutliers(prices) ?? 0;

    return MarketEstimate(
      estimatedValue: estimate,
      currency: 'USD',
      sampleCount: prices.length,
      source: 'Demo eBay active listings',
      checkedAt: DateTime.now(),
    );
  }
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

int _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }

  if (value is String) {
    return int.tryParse(value) ?? 0;
  }

  return 0;
}

String _asString(Object? value, {String fallback = ''}) {
  return value is String && value.isNotEmpty ? value : fallback;
}

String _functionMessage(FunctionException error) {
  final details = error.details;
  if (details is Map && details['error'] is String) {
    return details['error'] as String;
  }

  if (details is String && details.isNotEmpty) {
    return details;
  }

  return 'Pricing request failed (${error.status}).';
}
