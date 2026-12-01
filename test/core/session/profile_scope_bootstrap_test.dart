import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/profile_dio_client_provider.dart';
import 'package:guiautomotriz_mobile/core/session/session_generation_provider.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/features/ads/presentation/providers/ads_provider.dart';
import 'package:guiautomotriz_mobile/core/session/profile_data_scope.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/providers/home_providers.dart';
import 'package:guiautomotriz_mobile/features/notifications/presentation/providers/notifications_providers.dart';

class _Storage extends Mock implements SecureStorage {}

class _Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? stream,
          Future<void>? cancel) async =>
      ResponseBody.fromString(
          jsonEncode({
            'data': options.path.contains('unread-count') ? {'count': 0} : []
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          });
  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets(
      'real profile scope can read shared auth graph and hydrated notification cache',
      (tester) async {
    final storage = _Storage();
    when(storage.hasToken).thenAnswer((_) async => false);
    when(storage.getToken).thenAnswer((_) async => null);
    final root = ProviderContainer(
        overrides: [secureStorageProvider.overrideWithValue(storage)]);
    addTearDown(root.dispose);
    final client = root.read(dioClientProvider);
    client.dio.httpClientAdapter = _Adapter();
    final sharedAuth = root.read(authProvider.notifier);
    late ProviderSubscription<AsyncValue<int>> notificationSub;
    await tester.runAsync(() async {
      notificationSub =
          root.listen(unreadNotificationsCountProvider, (_, __) {});
      await root.read(unreadNotificationsCountProvider.future);
      await root.read(adsFeedProvider.future);
    });
    addTearDown(notificationSub.close);
    ProviderContainer? child;
    Widget scope(int generation, int epoch) => UncontrolledProviderScope(
        container: root,
        child: MaterialApp(
            home: ProfileDataScope(
          key: ValueKey(generation),
          generation: generation,
          transportEpoch: epoch,
          child: Consumer(builder: (context, ref, _) {
            child = ProviderScope.containerOf(context);
            ref.watch(homeTabProvider);
            ref.watch(authProvider);
            ref.watch(unreadNotificationsCountProvider);
            return const SizedBox.shrink();
          }),
        )));
    await tester.pumpWidget(scope(3, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(identical(child!.read(authProvider.notifier), sharedAuth), isTrue);
    expect(identical(child!.read(dioClientProvider), client), isTrue);
    expect(child!.read(unreadNotificationsCountProvider).requireValue, 0);
    expect(child!.read(sessionGenerationProvider),
        root.read(sessionGenerationProvider));
    final privateClient = child!.read(profileDioClientProvider);
    expect(identical(privateClient, client), isFalse);
    expect(privateClient.dio.options.extra['profileEpoch'], 0);
    privateClient.dio.httpClientAdapter = _Adapter();
    await tester.runAsync(() async {
      expect(await child!.read(adsFeedProvider.future), isEmpty);
    });
    expect(child!.read(adTrackerProvider), isEmpty);

    child!.read(homeTabProvider.notifier).state = MainNavigationTab.profile;
    final gate = root.read(profileTransportGateProvider.notifier);
    expect(gate.beginTransition(), isTrue);
    gate.acceptContext(userId: 'user', role: 'WORKSHOP');
    await tester.pumpWidget(scope(4, gate.snapshot.epoch));
    await tester.pump();
    final nextClient = child!.read(profileDioClientProvider);
    expect(identical(nextClient, privateClient), isFalse);
    expect(nextClient.dio.options.extra['profileEpoch'], 1);
    nextClient.dio.httpClientAdapter = _Adapter();
    await tester.runAsync(() async {
      expect(await child!.read(adsFeedProvider.future), isEmpty);
    });
    expect(child!.read(homeTabProvider), MainNavigationTab.home);
    expect(identical(child!.read(authProvider.notifier), sharedAuth), isTrue);
    expect(identical(child!.read(dioClientProvider), client), isTrue);
    expect(child!.read(unreadNotificationsCountProvider).requireValue, 0);
    expect(tester.takeException(), isNull);
  });
}
