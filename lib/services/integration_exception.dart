class IntegrationException implements Exception {
  const IntegrationException(this.message);

  final String message;

  @override
  String toString() => message;
}
