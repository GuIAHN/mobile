import '../../../../core/di/purchases_dependencies.dart';
export '../../../../core/di/purchases_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import 'dart:async';

import '../../../../shared/refresh/app_data_refresh.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/paged_list_notifier.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../domain/entities/consumer_purchase.dart';
import '../../domain/entities/purchases_result.dart';

final purchaseFilterProvider = StateProvider<PurchaseFilter>((ref) {
  ref.watch(sessionGenerationProvider);
  return PurchaseFilter.all;
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);

final _purchasesRevisionProvider =
    StateNotifierProvider<_PurchasesRevisionNotifier, int>((ref) {
  ref.watch(sessionGenerationProvider);
  return _PurchasesRevisionNotifier(ref.watch(socketServiceProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  socketServiceProvider
]);

class _PurchasesRevisionNotifier extends StateNotifier<int> {
  _PurchasesRevisionNotifier(SocketService socketService) : super(0) {
    _subscriptions = [
      socketService.onOfferUpdated.listen((_) => state++),
      socketService.onReconnect.listen((_) => state++),
    ];
  }

  late final List<StreamSubscription<dynamic>> _subscriptions;

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final consumerPurchasesProvider = FutureProvider<PurchasesResult>((ref) async {
  ref.watch(sessionGenerationProvider);
  ref.watch(_purchasesRevisionProvider);
  ref.watch(
      appDataRefreshProvider.select((state) => state[AppDataArea.purchases]));
  final filter = ref.watch(purchaseFilterProvider);
  final useCase = ref.watch(getConsumerPurchasesUseCaseProvider);
  final result = await useCase(filter: filter);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (purchases) => purchases,
  );
}, dependencies: [
  profileGenerationProvider,
  _purchasesRevisionProvider,
  appDataRefreshProvider,
  getConsumerPurchasesUseCaseProvider,
  purchaseFilterProvider,
  sessionGenerationProvider
]);

final paginatedPurchasesProvider = AsyncNotifierProvider.autoDispose.family<
        PagedListNotifier<ConsumerPurchase, String>,
        PagedListState<ConsumerPurchase>,
        String>(
    () => PagedListNotifier(
          firstPage: (ref, _) => ref.watch(consumerPurchasesProvider.future),
          nextPage: (ref, _, page, pageSize) async {
            final result = await ref.read(getConsumerPurchasesUseCaseProvider)(
                filter: ref.read(purchaseFilterProvider),
                page: page,
                pageSize: pageSize);
            return result.fold(
                (failure) => throw Exception(failure.message), (page) => page);
          },
          idOf: (purchase) => purchase.id,
        ),
    dependencies: [
      profileGenerationProvider,
      consumerPurchasesProvider,
      getConsumerPurchasesUseCaseProvider,
      purchaseFilterProvider,
      sessionGenerationProvider
    ]);
