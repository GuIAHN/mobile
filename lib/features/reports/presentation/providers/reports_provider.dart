import '../../../../core/di/session_dependencies.dart';
import '../../../../core/di/reports_dependencies.dart';
export '../../../../core/di/reports_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/providers/cache_for.dart';
import '../../../../core/session/session_generation_provider.dart';

import '../../domain/entities/store_dashboard.dart';

// --- Data Source & Repository Providers ---

// --- State Providers ---

/// A filter class for the dashboard to allow time selection up to 30 days
class DashboardFilter {
  final DateTime? from;
  final DateTime? to;

  DashboardFilter({this.from, this.to});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardFilter &&
          runtimeType == other.runtimeType &&
          from == other.from &&
          to == other.to;

  @override
  int get hashCode => from.hashCode ^ to.hashCode;
}

class DashboardFilterNotifier extends StateNotifier<DashboardFilter> {
  DashboardFilterNotifier()
      : super(
          DashboardFilter(
            from: DateTime.now().subtract(const Duration(days: 30)),
            to: DateTime.now(),
          ),
        );

  void updateDays(int days) {
    state = DashboardFilter(
      from: DateTime.now().subtract(Duration(days: days)),
      to: DateTime.now(),
    );
  }

  int get currentDays {
    if (state.from == null || state.to == null) return 30;
    return state.to!.difference(state.from!).inDays;
  }
}

final dashboardFilterProvider =
    StateNotifierProvider<DashboardFilterNotifier, DashboardFilter>((ref) {
  ref.watch(sessionGenerationProvider);
  return DashboardFilterNotifier();
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);

/// Alias temporal para los consumidores existentes del dashboard de tienda.
final storeDashboardFilterProvider = dashboardFilterProvider;

String? _formatDate(DateTime? date) {
  if (date == null) return null;
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

void _listenForDashboardRefresh(Ref ref) {
  final socketService = ref.watch(socketServiceProvider);
  final notificationSub = socketService.onNotification.listen((event) {
    if (const {
      'search.matched',
      'offer.bought',
      'offer.delivered',
      'offer.cancelled',
      'offer.updated',
      'offer.delivery_marked',
      'sale_case.opened',
      'sale_case.escalated',
      'sale_case.resolved',
      'store.sellers_changed',
      'search.declined',
    }.contains(event['tipo'])) {
      ref.invalidateSelf();
    }
  });
  final reconnectSub = socketService.onReconnect.listen((_) {
    ref.invalidateSelf();
  });

  ref.onDispose(() {
    notificationSub.cancel();
    reconnectSub.cancel();
  });
}

final storeDashboardProvider =
    FutureProvider.autoDispose<DashboardResponse>((ref) async {
  ref.cacheFor(const Duration(minutes: 1));

  final filter = ref.watch(dashboardFilterProvider);
  final userIdentity = ref.watch(
    sessionStateProvider.select((state) => (state.user?.id, state.user?.role)),
  );
  if (userIdentity.$1 == null || userIdentity.$2?.isStore != true) {
    throw Exception('Dashboard de tienda no autorizado');
  }

  _listenForDashboardRefresh(ref);

  final from = _formatDate(filter.from);
  final to = _formatDate(filter.to);
  return ref.watch(getStoreDashboardUseCaseProvider)(from: from, to: to);
}, dependencies: [
  profileGenerationProvider,
  sessionStateProvider,
  dashboardFilterProvider,
  getStoreDashboardUseCaseProvider,
  getProviderDashboardUseCaseProvider,
  getStoreResponseStatusUseCaseProvider,
  sessionGenerationProvider
]);

final storeResponseStatusProvider =
    FutureProvider.autoDispose<StoreResponseStatus>((ref) async {
  final userIdentity = ref.watch(
    sessionStateProvider.select((state) => (state.user?.id, state.user?.role)),
  );
  if (userIdentity.$1 == null || userIdentity.$2?.isStore != true) {
    throw Exception('Diagnóstico de tienda no autorizado');
  }
  return ref.watch(getStoreResponseStatusUseCaseProvider)();
}, dependencies: [
  profileGenerationProvider,
  sessionStateProvider,
  getStoreDashboardUseCaseProvider,
  getProviderDashboardUseCaseProvider,
  getStoreResponseStatusUseCaseProvider,
  sessionGenerationProvider
]);

final providerDashboardProvider =
    FutureProvider.autoDispose<DashboardResponse>((ref) async {
  ref.cacheFor(const Duration(minutes: 1));

  final filter = ref.watch(dashboardFilterProvider);
  final userIdentity = ref.watch(
    sessionStateProvider.select((state) => (state.user?.id, state.user?.role)),
  );
  final role = userIdentity.$2;
  if (userIdentity.$1 == null ||
      (role?.isMechanic != true && role?.isWorkshop != true)) {
    throw Exception('Dashboard de proveedor no autorizado');
  }

  _listenForDashboardRefresh(ref);

  return ref.watch(getProviderDashboardUseCaseProvider)(
    from: _formatDate(filter.from),
    to: _formatDate(filter.to),
  );
}, dependencies: [
  profileGenerationProvider,
  sessionStateProvider,
  dashboardFilterProvider,
  getStoreDashboardUseCaseProvider,
  getProviderDashboardUseCaseProvider,
  getStoreResponseStatusUseCaseProvider,
  sessionGenerationProvider
]);
