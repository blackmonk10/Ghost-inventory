class PricingMath {
  const PricingMath._();

  static double? medianWithoutOutliers(List<double> prices) {
    final normalized =
        prices
            .where((price) => price.isFinite && price > 0)
            .toList(growable: false)
          ..sort();

    if (normalized.isEmpty) {
      return null;
    }

    if (normalized.length < 4) {
      return _median(normalized);
    }

    final q1 = _percentile(normalized, 0.25);
    final q3 = _percentile(normalized, 0.75);
    final iqr = q3 - q1;
    final low = q1 - (1.5 * iqr);
    final high = q3 + (1.5 * iqr);
    final filtered = normalized
        .where((price) => price >= low && price <= high)
        .toList(growable: false);

    return _median(filtered.isEmpty ? normalized : filtered);
  }

  static double _median(List<double> values) {
    final middle = values.length ~/ 2;
    if (values.length.isOdd) {
      return values[middle];
    }

    return (values[middle - 1] + values[middle]) / 2;
  }

  static double _percentile(List<double> values, double percentile) {
    final position = (values.length - 1) * percentile;
    final lower = position.floor();
    final upper = position.ceil();

    if (lower == upper) {
      return values[lower];
    }

    final weight = position - lower;
    return values[lower] + ((values[upper] - values[lower]) * weight);
  }
}
