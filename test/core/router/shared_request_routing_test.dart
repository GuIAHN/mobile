import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/router/app_router.dart';
import 'package:guiautomotriz_mobile/core/router/route_names.dart';
import 'package:guiautomotriz_mobile/core/session/auth_state.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';
import 'package:guiautomotriz_mobile/core/di/received_searches_dependencies.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/core/theme/app_typography.dart';
import '../../features/home/presentation/widgets/sprint1_accessibility_test.dart'
    show loadQaFonts, capture;

import 'package:guiautomotriz_mobile/core/session/main_navigation_state.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_threads_result.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';

// Widget tests run on a virtual clock. Supply the same manifest and brand
// artwork from memory so asynchronous disk reads cannot outlive a frame.
class _BrandAssets extends CachingAssetBundle {
  final files = <String, ByteData>{};
  Future<void> prepare() async {
    for (final name in [
      'AssetManifest.bin',
      'assets/images/logo.png',
      'assets/images/logo_icon_zoom.png'
    ]) {
      files[name] = ByteData.sublistView(
          await File('build/unit_test_assets/$name').readAsBytes());
    }
  }

  @override
  Future<ByteData> load(String key) => files.containsKey(key)
      ? SynchronousFuture(files[key]!)
      : rootBundle.load(key);

  Future<void> cacheLogo(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final imageKey = await AssetImage(name)
          .obtainKey(ImageConfiguration(bundle: this, devicePixelRatio: 1));
      final codec =
          await ui.instantiateImageCodec(Uint8List.sublistView(files[name]!));
      final frame = await codec.getNextFrame();
      codec.dispose();
      PaintingBinding.instance.imageCache.putIfAbsent(
          imageKey,
          () => OneFrameImageStreamCompleter(
              Future.value(ImageInfo(image: frame.image))));
    });
  }
}

class _Storage extends SecureStorage {
  _Storage(this.signedIn);
  bool signedIn;
  int sessionChecks = 0;
  @override
  Future<bool> hasToken() async {
    sessionChecks++;
    return signedIn;
  }

  @override
  Future<bool> hasSeenOnboarding() async => true;
}

class _Reader implements ReceivedSearches {
  final tokens = <String>[];
  final ids = <String>[];
  final shared = <ReceivedSummary>[];
  @override
  Future<OpenedSearch> openLink(String token) async {
    tokens.add(token);
    final index = token.startsWith('A') ? 0 : 1;
    final id = 'request-$index';
    final first = !shared.any((s) => s.id == id);
    if (first) {
      shared.insert(0, (
        id: id,
        title: index == 0 ? 'Pastillas de freno' : 'Filtro de aceite',
        vehicle: index == 0 ? 'Toyota Corolla 2018' : 'Chevrolet Aveo 2012',
        status: index == 0 ? 'OPEN' : 'CLOSED'
      ));
    }
    return (requestId: id, firstOpen: first);
  }

  @override
  Future<OpenedSearch> reopen(String id) async =>
      (requestId: id, firstOpen: false);
  @override
  Future<ReceivedPage> list(int page) async =>
      (items: shared.toList(), hasNext: false);
  @override
  Future<SharedRequest> read(String id, {required int page}) async {
    ids.add(id);
    final row = shared.firstWhere((s) => s.id == id);
    return SharedRequest(
        title: row.title,
        vehicle: row.vehicle,
        quantity: 2,
        status: row.status,
        category: 'Frenos',
        photos: const [],
        page: page,
        pageSize: 20,
        total: 1,
        quotes: const [
          SharedQuote(
              alias: 'Tienda RP-123456',
              quantity: 2,
              unitPrice: 19,
              subtotal: 38,
              delivery: 3,
              total: 41,
              historical: false,
              changed: false)
        ]);
  }
}

void main() {
  final assets = _BrandAssets();
  setUpAll(() async {
    await loadQaFonts();
    await assets.prepare();
  });
  final first = 'A' * 43;
  final second = 'B' * 43;

  test('only the canonical host and the shared-request path are recognized',
      () {
    expect(RouteNames.isSharedRequest(Uri.parse('/s/$first')), isTrue);
    for (final input in [
      'https://example.invalid/s/$first',
      'http://guiahn.com/s/$first',
      '/stores/$first',
      '/s/$first/edit',
      '/s/',
    ]) {
      expect(RouteNames.isSharedRequest(Uri.parse(input)), isFalse);
    }
  });

  testWidgets(
      'Solicitudes opens the shared history even when the personal inbox is empty',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final refresh = ChangeNotifier();
    final storage = _Storage(true);
    final router =
        AppRouter(storage, refresh, initialLocation: RouteNames.home).router;
    addTearDown(router.dispose);
    final key = GlobalKey();
    await assets.cacheLogo(tester, 'assets/images/logo_icon_zoom.png');
    final reader = _Reader();
    await reader.openLink(first);
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: ProviderScope(
            overrides: [
              homeTabProvider.overrideWith((ref) => MainNavigationTab.requests),
              consumerRequestsProvider.overrideWith(
                  (ref) async => const ChatThreadsResult(threads: [])),
              secureStorageProvider.overrideWithValue(storage),
              receivedSearchesProvider.overrideWithValue(reader),
            ],
            child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                routerConfig: router,
                builder: (ctx, child) =>
                    DefaultAssetBundle(bundle: assets, child: child!)))));
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes solicitudes'), findsOneWidget);
    await capture(tester, key, '00-solicitudes');
    await tester.tap(find.text('Compartidas'));
    await tester.pumpAndSettle();
    expect(find.text('Pastillas de freno'), findsOneWidget);
  });

  for (final signedIn in [false, true]) {
    testWidgets(
        'cold and warm links, session required: initially signed in $signedIn',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.defaultRouteNameTestValue = 'https://guiahn.com/s/$first';
      addTearDown(dispatcher.clearDefaultRouteNameTestValue);
      final refresh = ChangeNotifier();
      final storage = _Storage(signedIn);
      var status =
          signedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated;
      final router =
          AppRouter(storage, refresh, authStatus: () => status).router;
      addTearDown(router.dispose);
      final reader = _Reader();
      final key = GlobalKey();
      if (!signedIn) await assets.cacheLogo(tester, 'assets/images/logo.png');
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: ProviderScope(
              overrides: [
                receivedSearchesProvider.overrideWithValue(reader),
                secureStorageProvider.overrideWithValue(storage)
              ],
              child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light(),
                  routerConfig: router,
                  builder: (context, child) => DefaultTextStyle(
                      style: AppTypography.body,
                      child: DefaultAssetBundle(
                          bundle: assets, child: child!))))));
      await tester.pumpAndSettle();
      if (!signedIn) {
        expect(reader.tokens, isEmpty);
        expect(find.textContaining('Inicia sesión para ver esta solicitud'),
            findsOneWidget);
        await tester.pump(const Duration(milliseconds: 500));
        await capture(tester, key, '01-iniciar-sesion');
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.textContaining('para ver esta solicitud'), findsNothing);
        await router.routeInformationProvider.didPushRouteInformation(
            RouteInformation(uri: Uri.parse('https://guiahn.com/s/$first')));
        await tester.pumpAndSettle();
        router.go(RouteNames.registerUser);
        await tester.pumpAndSettle();
        expect(reader.tokens, isEmpty);
        router.go(RouteNames.login);
        await tester.pumpAndSettle();
        expect(find.textContaining('para ver esta solicitud'), findsOneWidget);
        storage.signedIn = true;
        status = AuthStatus.loading;
        refresh.notifyListeners();
        await tester.pumpAndSettle();
        expect(reader.tokens, isEmpty);
        status = AuthStatus.authenticated;
        refresh.notifyListeners();
        await tester.pumpAndSettle();
      }
      expect(reader.tokens, [first]);
      expect(reader.ids, ['request-0']);
      expect(find.text('Pastillas de freno'), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path,
          RouteNames.receivedDetail('request-0'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      if (!signedIn) await capture(tester, key, '03-solicitud');
      await router.routeInformationProvider.didPushRouteInformation(
          RouteInformation(uri: Uri.parse('https://guiahn.com/s/$second')));
      await tester.pumpAndSettle();
      expect(reader.tokens, [first, second]);
      expect(find.text('Filtro de aceite'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Compartidas'), findsOneWidget);
      expect(find.text('Pastillas de freno'), findsOneWidget);
      expect(find.text('Filtro de aceite'), findsOneWidget);
      if (!signedIn) await capture(tester, key, '02-compartidas');
      await tester.tap(find.text('Pastillas de freno'));
      await tester.pumpAndSettle();
      expect(reader.ids.last, 'request-0');
    },
        variant: const TargetPlatformVariant(
            {TargetPlatform.android, TargetPlatform.iOS}));
  }
}
