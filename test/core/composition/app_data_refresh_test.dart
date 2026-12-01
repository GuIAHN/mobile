import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/composition/app_data_refresh_integration.dart';
import 'package:guiautomotriz_mobile/core/session/profile_generation_provider.dart';
import 'package:guiautomotriz_mobile/shared/refresh/app_data_refresh.dart';
import 'package:guiautomotriz_mobile/features/purchases/presentation/providers/purchases_providers.dart';
import 'package:guiautomotriz_mobile/features/purchases/domain/entities/purchases_result.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/providers/home_providers.dart';
import 'package:guiautomotriz_mobile/features/home/domain/entities/top_providers_result.dart';

void main() {
  test('root refresh composition is lazy and refreshes only affected areas',
      () async {
    var purchases = 0;
    var directory = 0;
    final container = ProviderContainer(overrides: [
      consumerPurchasesProvider.overrideWith((ref) async {
        purchases++;
        return const PurchasesResult(purchases: []);
      }),
      homeTopProvidersProvider.overrideWith((ref) async {
        directory++;
        return const TopProvidersResult(mechanics: [], workshops: []);
      }),
    ]);
    addTearDown(container.dispose);
    container.read(appDataRefreshCoordinatorProvider);
    expect(purchases, 0);
    expect(directory, 0);
    final purchaseSubscription =
        container.listen(consumerPurchasesProvider, (_, __) {});
    final directorySubscription =
        container.listen(homeTopProvidersProvider, (_, __) {});
    addTearDown(purchaseSubscription.close);
    addTearDown(directorySubscription.close);
    await container.read(consumerPurchasesProvider.future);
    await container.read(homeTopProvidersProvider.future);
    container
        .read(appDataRefreshProvider.notifier)
        .refresh({AppDataArea.purchases});
    await container.read(consumerPurchasesProvider.future);
    expect(purchases, 2);
    expect(directory, 1);
    container
        .read(appDataRefreshProvider.notifier)
        .refresh({AppDataArea.purchases, AppDataArea.providerDirectory});
    await container.read(consumerPurchasesProvider.future);
    await container.read(homeTopProvidersProvider.future);
    expect(purchases, 3);
    expect(directory, 2);
  });
  test('refresh intents never cross profile scopes', () {
    final root = ProviderContainer();
    final first = ProviderContainer(
        parent: root,
        overrides: [profileGenerationProvider.overrideWithValue(1)]);
    final second = ProviderContainer(
        parent: root,
        overrides: [profileGenerationProvider.overrideWithValue(2)]);
    addTearDown(root.dispose);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    first.read(appDataRefreshProvider.notifier).refresh({AppDataArea.requests});
    expect(first.read(appDataRefreshProvider)[AppDataArea.requests], 1);
    expect(second.read(appDataRefreshProvider), isEmpty);
    expect(root.read(appDataRefreshProvider), isEmpty);
  });
}
