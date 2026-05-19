import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/item_model.dart';
import 'repositories/inventory_repository.dart';
import 'services/auth_service.dart';
import 'services/integration_exception.dart';
import 'services/photo_identification_service.dart';
import 'services/pricing_service.dart';
import 'services/valuation_service.dart';

typedef InventoryRepositoryFactory = InventoryRepository Function(AppUser user);

class AppDependencies {
  const AppDependencies({
    required this.authService,
    required this.inventoryRepositoryFor,
    required this.photoIdentificationService,
    required this.isSupabaseConfigured,
    this.requiresConfiguration = false,
  });

  final AuthService authService;
  final InventoryRepositoryFactory inventoryRepositoryFor;
  final PhotoIdentificationService photoIdentificationService;
  final bool isSupabaseConfigured;
  final bool requiresConfiguration;

  factory AppDependencies.supabase(SupabaseClient client) {
    final pricingService = SupabasePricingService(client);
    return AppDependencies(
      authService: SupabaseAuthService(client),
      photoIdentificationService: SupabasePhotoIdentificationService(client),
      inventoryRepositoryFor: (user) => SupabaseInventoryRepository(
        client: client,
        pricingService: pricingService,
        userId: user.id,
      ),
      isSupabaseConfigured: true,
    );
  }

  factory AppDependencies.unconfigured() {
    return AppDependencies(
      authService: const UnavailableAuthService(),
      photoIdentificationService: const NoopPhotoIdentificationService(),
      inventoryRepositoryFor: (_) =>
          throw const IntegrationException('Supabase is not configured.'),
      isSupabaseConfigured: false,
      requiresConfiguration: true,
    );
  }

  factory AppDependencies.demo() {
    return AppDependencies(
      authService: DemoAuthService(),
      photoIdentificationService: const NoopPhotoIdentificationService(),
      inventoryRepositoryFor: (user) => LocalInventoryRepository(
        initialItems: _demoItemsFor(user.id),
        pricingService: const DemoPricingService(),
        userId: user.id,
      ),
      isSupabaseConfigured: false,
    );
  }
}

List<ItemModel> _demoItemsFor(String userId) {
  return const ValuationService().initialItems
      .map((item) => item.copyWith(userId: userId))
      .toList(growable: false);
}
