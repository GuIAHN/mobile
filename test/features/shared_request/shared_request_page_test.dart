import 'package:guiautomotriz_mobile/core/di/received_searches_dependencies.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/shared_request/presentation/shared_request_page.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart'
    show loadQaFonts;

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
    child: MaterialApp(home: SharedRequestPage(requestId: token)));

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
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Tienda 2'), findsOneWidget);
    expect(pages, [1, 2]);
    await tester.ensureVisible(find.text('Anterior'));
    await tester.tap(find.text('Anterior'));
    await tester.pumpAndSettle();
    expect(pages, [1, 2, 1]);
  });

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
