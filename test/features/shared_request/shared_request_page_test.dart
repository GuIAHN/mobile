import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/di/received_searches_dependencies.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/shared_request/presentation/shared_request_page.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart'
    show capture, loadQaFonts;

class _Reader extends Fake implements ReceivedSearches {
  _Reader(this.callback);
  final Future<SharedRequest> Function(String, int) callback;
  @override
  Future<SharedRequest> read(String token, {required int page}) =>
      callback(token, page);
}

SharedRequest _data(int page) => SharedRequest(
    title: 'Discos de freno',
    vehicle: 'Toyota Corolla',
    quantity: 1,
    status: 'OPEN',
    photos: const [],
    page: page,
    total: 2,
    pageSize: 1,
    quotes: [
      SharedQuote(
          alias: 'Tienda $page',
          quantity: 1,
          subtotal: 20,
          total: 20,
          historical: false,
          changed: false)
    ]);

Widget _app(ReceivedSearches reader, String token) => ProviderScope(
    overrides: [receivedSearchesProvider.overrideWithValue(reader)],
    child: MaterialApp(
        theme: AppTheme.light(), home: SharedRequestPage(requestId: token)));

void main() {
  setUpAll(loadQaFonts);
  testWidgets(
      'request photos open read-only and the empty quote list is explicit',
      (tester) async {
    final reader = _Reader((_, __) async => const SharedRequest(
        title: 'Discos de freno',
        vehicle: 'Toyota Corolla',
        quantity: 1,
        status: 'EXPIRED',
        photos: [
          'https://images.example.invalid/a.jpg',
          'https://images.example.invalid/b.jpg'
        ],
        quotes: [],
        page: 1,
        pageSize: 20,
        total: 0));
    await tester.pumpWidget(_app(reader, 'A' * 43));
    await tester.pumpAndSettle();
    expect(find.text('Vencida'), findsOneWidget);
    expect(find.text('Todavía no hay cotizaciones.'), findsOneWidget);
    expect(find.byKey(const Key('edit-request')), findsNothing);
    final thumbnail = find.bySemanticsLabel('Ver foto 1 de 2');
    await tester.ensureVisible(thumbnail);
    await tester.tap(thumbnail);
    await tester.pumpAndSettle();
    expect(find.text('Foto 1 de 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Foto siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Foto 2 de 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar fotos'));
    await tester.pumpAndSettle();
    expect(find.text('Solicitud compartida'), findsOneWidget);
  });
  testWidgets('opens a saved request, browses real pages and shows pickup',
      (tester) async {
    final pages = <int>[];
    final reader = _Reader((token, page) async {
      pages.add(page);
      return _data(page);
    });
    await tester.pumpWidget(_app(reader, 'A' * 43));
    await tester.pumpAndSettle();
    expect(find.text('Discos de freno'), findsOneWidget);
    expect(find.text('Tienda 1'), findsOneWidget);
    expect(find.text('Retiro en tienda'), findsOneWidget);
    await tester.ensureVisible(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Tienda 2'), findsOneWidget);
    expect(pages, [1, 2]);
    await tester.ensureVisible(find.text('Anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anterior'));
    await tester.pumpAndSettle();
    expect(pages, [1, 2, 1]);
  });

  for (final (width, scale) in [(320.0, 2.0), (430.0, 1.0)]) {
    testWidgets(
        'quote breakdown, refresh and reduced motion at ${width.toInt()} dp',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, width == 320 ? 640 : 752);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.reset);
      final platform = tester.binding.platformDispatcher;
      platform.textScaleFactorTestValue = scale;
      platform.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(platform.clearTextScaleFactorTestValue);
      addTearDown(platform.clearAccessibilityFeaturesTestValue);

      final pending = Completer<SharedRequest>();
      var reads = 0;
      final reader = _Reader((_, __) {
        reads++;
        return pending.future;
      });
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [receivedSearchesProvider.overrideWithValue(reader)],
            child: MaterialApp(
              theme: AppTheme.light(),
              debugShowCheckedModeBanner: false,
              initialRoute: '/detalle',
              routes: {
                '/': (_) => const Scaffold(),
                '/detalle': (_) => const SharedRequestPage(requestId: 'saved'),
              },
            ),
          )));
      expect(find.text('Cargando solicitud…'), findsOneWidget);
      pending.complete(SharedRequest(
        title: 'Amortiguadores delanteros',
        vehicle: 'Mitsubishi Montero Sport 2018',
        category: 'Suspensión',
        partType: 'ORIGINAL',
        description: 'Para las dos ruedas delanteras.',
        expiresAt: DateTime(2026, 12, 8, 16, 30),
        quantity: 2,
        status: 'EXPIRED',
        photos: const [],
        page: 1,
        pageSize: 20,
        total: 2,
        quotes: const [
          SharedQuote(
              alias: 'Tienda RP-654321',
              brand: 'KYB',
              quantity: 2,
              unitPrice: 65,
              subtotal: 130,
              delivery: 0,
              total: 130,
              historical: true,
              changed: false),
          SharedQuote(
              alias: 'Tienda RP-123456',
              brand: 'Monroe',
              quantity: 2,
              unitPrice: 72,
              subtotal: 144,
              total: 144,
              historical: true,
              changed: true),
        ],
      ));
      await tester.pumpAndSettle();
      expect(find.text('Vencida'), findsOneWidget);
      final refresh = find.byTooltip('Actualizar solicitud');
      expect(tester.getSize(refresh).shortestSide, greaterThanOrEqualTo(48));
      expect(tester.getSize(find.byTooltip('Volver')).shortestSide,
          greaterThanOrEqualTo(48));
      expect(tester.getTopLeft(refresh).dy, greaterThanOrEqualTo(24));
      await tester.tap(refresh);
      await tester.pumpAndSettle();
      expect(reads, 2);
      for (final label in [
        'OEM',
        '08/12/2026 16:30',
        'Gratis',
        'Retiro en tienda',
        'La solicitud cambió después de esta cotización.'
      ]) {
        final target = find.textContaining(label);
        await tester.scrollUntilVisible(target, 180);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.text(r'$144.00 USD', findRichText: true), findsOneWidget);
      if (width == 430) await capture(tester, key, '04-cotizaciones');
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Solicitud compartida'), findsNothing);
    });
  }

  testWidgets(
      'new link replaces stale content, network errors can retry, revoked links show no data',
      (tester) async {
    final old = Completer<SharedRequest>();
    var tries = 0;
    final reader = _Reader((token, page) async {
      if (token.startsWith('A')) return old.future;
      if (++tries == 1) throw SharedRequestProblem.connection;
      throw SharedRequestProblem.unavailable;
    });
    await tester.pumpWidget(_app(reader, 'A' * 43));
    await tester.pump();
    await tester.pumpWidget(_app(reader, 'B' * 43));
    await tester.pumpAndSettle();
    old.complete(_data(1));
    await tester.pumpAndSettle();
    expect(find.text('Discos de freno'), findsNothing);
    expect(find.text('Reintentar'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ya no está disponible'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
    expect(tries, 2);
  });
}
