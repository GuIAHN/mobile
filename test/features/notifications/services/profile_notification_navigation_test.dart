import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/router/app_router.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/account_profiles.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:guiautomotriz_mobile/core/notifications/notification_route_resolver.dart';
import 'package:guiautomotriz_mobile/core/composition/profile_notification_navigation.dart';
import '../../auth/presentation/providers/profile_switch_test.dart';

class _Client extends Mock implements DioClient {}

void main() {
  test('typed notifications identify profile but direct chat stays neutral',
      () {
    expect(
        NotificationRouteResolver.requiredProfile(
            type: 'offer.request_changed', data: {}),
        UserRole.store);
    expect(
        NotificationRouteResolver.requiredProfile(
            type: 'offer.updated', data: {}),
        UserRole.workshop);
    expect(
        NotificationRouteResolver.requiredProfile(
            type: 'offer.inquiry', data: {}),
        UserRole.workshop);
    expect(
        NotificationRouteResolver.requiredProfile(
            type: 'message.new', data: {'conversationId': 'c1'}),
        isNull);
    expect(NotificationRouteResolver.profileForDestination('/sales/r1'),
        UserRole.store);
    expect(
        NotificationRouteResolver.profileForDestination(
            '/purchases/r1?offerUpdated=o1'),
        UserRole.workshop);
  });
  test('production router is replaced with fresh Home at profile boundary',
      () async {
    final repository = MockProfiles(), storage = MockStorage();
    final gate = ProfileTransportGate();
    final auth = ProfileAuthHarness(profiles: repository, gate: gate);
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith((ref) => auth),
      secureStorageProvider.overrideWithValue(storage)
    ]);
    addTearDown(container.dispose);
    addTearDown(gate.dispose);
    final old = container.read(appRouterProvider);
    old.go('/chats/old');
    final workshop = storeUser.copyWith(
        role: UserRole.workshop,
        profiles: const AccountProfiles(
            active: UserRole.workshop, storeId: 's1', workshopId: 'w1'));
    when(() => repository.switchProfile(UserRole.workshop, 'u1'))
        .thenAnswer((_) async => Right(workshop));
    await auth.switchProfile(UserRole.workshop);
    final next = container.read(appRouterProvider);
    expect(identical(old, next), isFalse);
    expect(next.routeInformationProvider.value.uri.path, '/home');
  });
  for (final accept in [false, true]) {
    testWidgets(
        'other-profile notification ${accept ? 'switches before opening' : 'cancels without changing role or opening'}',
        (tester) async {
      final repository = MockProfiles();
      final gate = ProfileTransportGate();
      final auth = ProfileAuthHarness(profiles: repository, gate: gate);
      final workshop = storeUser.copyWith(
          role: UserRole.workshop,
          profiles: const AccountProfiles(
              active: UserRole.workshop, storeId: 's1', workshopId: 'w1'));
      when(() => repository.switchProfile(UserRole.workshop, 'u1'))
          .thenAnswer((_) async => Right(workshop));
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith((ref) => auth),
        profileTransportGateProvider.overrideWith((ref) => gate),
        appRouterProvider.overrideWith((ref) {
          final revision =
              ref.watch(authProvider.select((state) => state.profileRevision));
          final router = GoRouter(
              initialLocation: revision == 0 ? '/old' : '/home',
              routes: [
                for (final path in ['/old', '/home', '/purchases/r1'])
                  GoRoute(
                      path: path,
                      builder: (_, __) => Scaffold(body: Text('Page $path'))),
              ]);
          ref.onDispose(router.dispose);
          return router;
        }),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: Consumer(
              builder: (context, ref, _) => MaterialApp.router(
                  theme: AppTheme.light(),
                  routerConfig: ref.watch(appRouterProvider)))));
      await tester.pumpAndSettle();
      final opened = container
          .read(profileNotificationNavigationProvider)
          .open(destination: '/purchases/r1', target: UserRole.workshop);
      await tester.pumpAndSettle();
      expect(find.text('Cambiar y abrir'), findsOneWidget);
      expect(find.textContaining('descartarán'), findsOneWidget);
      expect(auth.state.user!.role, UserRole.store);
      await tester.tap(find.text(accept ? 'Cambiar y abrir' : 'Cancelar'));
      await tester.pumpAndSettle();
      expect(await opened, accept);
      if (accept) {
        expect(auth.state.user!.role, UserRole.workshop);
        expect(find.text('Page /purchases/r1'), findsOneWidget);
        container.read(appRouterProvider).pop();
        await tester.pumpAndSettle();
        expect(find.text('Page /home'), findsOneWidget);
        expect(find.text('Page /old'), findsNothing);
      } else {
        verifyNever(() => repository.switchProfile(UserRole.workshop, 'u1'));
        expect(find.text('Page /old'), findsOneWidget);
      }
    });
  }
  testWidgets('direct conversation is opened without switching profiles',
      (tester) async {
    final repository = MockProfiles();
    final gate = ProfileTransportGate();
    addTearDown(gate.dispose);
    final auth = ProfileAuthHarness(profiles: repository, gate: gate);
    final client = _Client();
    when(() => client.get('conversations/direct')).thenAnswer((_) async =>
        Response(
            requestOptions: RequestOptions(path: ''),
            data: {'id': 'direct', 'offerId': null}));
    final router = GoRouter(routes: [
      GoRoute(
          path: '/', builder: (_, __) => const Scaffold(body: Text('Inicio'))),
      GoRoute(
          path: '/chats/direct',
          builder: (_, __) => const Scaffold(body: Text('Chat directo')))
    ]);
    addTearDown(router.dispose);
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith((ref) => auth),
      dioClientProvider.overrideWithValue(client),
      appRouterProvider.overrideWithValue(router)
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child:
            MaterialApp.router(theme: AppTheme.light(), routerConfig: router)));
    await tester.pumpAndSettle();
    final opened = container
        .read(profileNotificationNavigationProvider)
        .open(destination: '/chats/direct');
    await tester.pumpAndSettle();
    expect(await opened, isTrue);
    expect(find.text('Chat directo'), findsOneWidget);
    verifyNever(() => repository.switchProfile(UserRole.workshop, 'u1'));
    expect(auth.state.user!.role, UserRole.store);
  });
}
