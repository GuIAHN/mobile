import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/refresh/app_data_refresh.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';
import '../../features/home/presentation/providers/home_providers.dart';
import '../../features/purchases/presentation/providers/purchases_providers.dart';
import '../../features/reports/presentation/providers/reports_provider.dart';
import '../session/profile_generation_provider.dart';

/// Wires shared refresh intents to concrete query owners inside the current
/// profile scope. No feature knows another feature's providers.
final appDataRefreshCoordinatorProvider = Provider<void>((ref) {
  ref.listen(appDataRefreshProvider, (previous, next) {
    bool changed(AppDataArea area) =>
        (previous?[area] ?? 0) != (next[area] ?? 0);
    if (changed(AppDataArea.requests)) {
      ref.invalidate(consumerRequestsProvider);
      ref.invalidate(myConversationsProvider);
      ref.invalidate(requestDetailProvider);
      ref.invalidate(storeSalesRequestsProvider);
      ref.invalidate(storeRequestsByStatusProvider);
      ref.invalidate(chatConversationsProvider);
      ref.invalidate(chatConversationDetailsProvider);
    }
    if (changed(AppDataArea.providerDirectory)) {
      ref.invalidate(providerDetailProvider);
      ref.invalidate(homeItemsProvider);
      ref.invalidate(paginatedProvidersProvider);
      ref.invalidate(homeTopProvidersProvider);
    }
    if (changed(AppDataArea.purchases)) {
      ref.invalidate(consumerPurchasesProvider);
    }
    if (changed(AppDataArea.salesMetrics)) {
      ref.invalidate(storeDashboardProvider);
      ref.invalidate(providerDashboardProvider);
    }
  });
}, dependencies: [
  profileGenerationProvider,
  appDataRefreshProvider,
  consumerRequestsProvider,
  myConversationsProvider,
  requestDetailProvider,
  storeSalesRequestsProvider,
  storeRequestsByStatusProvider,
  chatConversationsProvider,
  chatConversationDetailsProvider,
  providerDetailProvider,
  homeItemsProvider,
  paginatedProvidersProvider,
  homeTopProvidersProvider,
  consumerPurchasesProvider,
  storeDashboardProvider,
  providerDashboardProvider
]);

class AppDataRefreshIntegration extends ConsumerWidget {
  const AppDataRefreshIntegration({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appDataRefreshCoordinatorProvider);
    return child;
  }
}
