import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/reports_dependencies.dart';
import '../../../../core/providers/cache_for.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/session/profile_generation_provider.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../../../shared/refresh/app_data_refresh.dart';
import '../../domain/entities/store_dashboard.dart';

final storeBillingBalanceProvider =
    FutureProvider.autoDispose<StoreBillingBalance>((ref) async {
  ref.cacheFor(const Duration(minutes: 1));
  ref.watch(sessionGenerationProvider);
  ref.watch(appDataRefreshProvider
      .select((state) => state[AppDataArea.salesMetrics]));

  final socket = ref.watch(socketServiceProvider);
  final updates = socket.onOfferUpdated.listen((_) => ref.invalidateSelf());
  final reconnect = socket.onReconnect.listen((_) => ref.invalidateSelf());
  ref.onDispose(() {
    updates.cancel();
    reconnect.cancel();
  });

  return ref.watch(getStoreBillingBalanceUseCaseProvider)();
}, dependencies: [
  appDataRefreshProvider,
  profileGenerationProvider,
  getStoreBillingBalanceUseCaseProvider,
  sessionGenerationProvider,
  socketServiceProvider,
]);
