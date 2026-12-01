import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/composition/app_data_refresh_integration.dart';
import 'package:guiautomotriz_mobile/core/di/session_dependencies.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/core/session/auth_state.dart';
import 'package:guiautomotriz_mobile/features/reports/domain/entities/store_dashboard.dart';
import 'package:guiautomotriz_mobile/features/reports/domain/repositories/reports_repository.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/providers/reports_provider.dart';
import 'package:guiautomotriz_mobile/shared/refresh/app_data_refresh.dart';

class Repository extends Mock implements ReportsRepository {}

class Socket extends Mock implements SocketService {}

const empty = DashboardResponse(scope: 'STORE', computedAt: 'now', groups: []);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'period changes invalidate the cached dashboard and preserve the API date contract',
      () async {
    final repo = Repository();
    final socket = Socket();
    when(() => socket.onNotification)
        .thenAnswer((_) => const Stream<Map<String, dynamic>>.empty());
    when(() => socket.onReconnect)
        .thenAnswer((_) => const Stream<void>.empty());
    when(() => repo.getStoreDashboard(
        from: any(named: 'from'),
        to: any(named: 'to'))).thenAnswer((_) async => empty);
    final container = ProviderContainer(overrides: [
      sessionStateProvider.overrideWithValue(const AuthState(
          status: AuthStatus.authenticated,
          user: User(
              id: 'store-user',
              email: 'qa@example.test',
              name: 'Tienda',
              role: UserRole.store))),
      reportsRepositoryProvider.overrideWithValue(repo),
      socketServiceProvider.overrideWithValue(socket),
    ]);
    addTearDown(container.dispose);
    final sub = container.listen(storeDashboardProvider, (_, __) {});
    addTearDown(sub.close);
    await container.read(storeDashboardProvider.future);
    container.read(storeDashboardFilterProvider.notifier).updateDays(7);
    await container.read(storeDashboardProvider.future);
    final calls = verify(() => repo.getStoreDashboard(
        from: captureAny(named: 'from'), to: captureAny(named: 'to'))).captured;
    expect(calls, hasLength(4));
    expect(calls[0], isNot(calls[2]));
    expect(calls[1], calls[3]);
    expect(calls[2], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });
  test('seller changes refresh cached metrics through root composition',
      () async {
    var loads = 0;
    final container = ProviderContainer(overrides: [
      providerDashboardProvider.overrideWith((ref) async => empty),
      storeDashboardProvider.overrideWith((ref) async {
        loads++;
        return empty;
      })
    ]);
    addTearDown(container.dispose);
    container.read(appDataRefreshCoordinatorProvider);
    expect(loads, 0);
    final sub = container.listen(storeDashboardProvider, (_, __) {});
    addTearDown(sub.close);
    await container.read(storeDashboardProvider.future);
    container
        .read(appDataRefreshProvider.notifier)
        .refresh({AppDataArea.salesMetrics});
    await container.read(storeDashboardProvider.future);
    expect(loads, 2);
  });
  test('workshop profile cannot load store statistics', () async {
    final repo = Repository();
    final container = ProviderContainer(overrides: [
      sessionStateProvider.overrideWithValue(const AuthState(
          status: AuthStatus.authenticated,
          user: User(
              id: 'dual',
              email: 'qa@example.test',
              name: 'Negocio',
              role: UserRole.workshop))),
      reportsRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
    await expectLater(
        container.read(storeDashboardProvider.future), throwsException);
    verifyNever(() =>
        repo.getStoreDashboard(from: any(named: 'from'), to: any(named: 'to')));
  });
}
