import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';
import 'package:guiautomotriz_mobile/features/shared_request/presentation/shared_request_history_page.dart';
import 'package:guiautomotriz_mobile/core/di/received_searches_dependencies.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart'
    show loadQaFonts;

class _History extends Fake implements ReceivedSearches {
  _History(this.response);
  Future<ReceivedPage> Function(int) response;
  @override
  Future<ReceivedPage> list(int page) => response(page);
}

void main() {
  setUpAll(loadQaFonts);
  for (final width in [320.0, 430.0]) {
    testWidgets(
        'loading, retry, empty and accessible rows at ${width}dp with enlarged text',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 820);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final waiting = Completer<ReceivedPage>();
      final api = _History((_) => waiting.future);
      final key = GlobalKey();
      await tester.pumpWidget(ProviderScope(
          overrides: [receivedSearchesProvider.overrideWithValue(api)],
          child: MaterialApp(
              builder: (ctx, child) => MediaQuery(
                  data: MediaQuery.of(ctx).copyWith(
                      textScaler: const TextScaler.linear(2),
                      disableAnimations: true,
                      padding: const EdgeInsets.only(top: 32, bottom: 20)),
                  child: child!),
              home: SharedRequestHistoryPage(key: key))));
      expect(find.text('Compartidas'), findsOneWidget);
      expect(find.textContaining('Aquí aparecerán'), findsNothing);
      waiting.completeError(SharedRequestProblem.connection);
      await tester.pumpAndSettle();
      expect(find.textContaining('Comprueba tu conexión'), findsOneWidget);
      api.response = (_) async => (items: <ReceivedSummary>[], hasNext: false);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Aquí aparecerán'), findsOneWidget);
      api.response = (_) async => (
            items: [
              (
                id: '1',
                title: 'Pastillas de freno delanteras',
                vehicle: 'Toyota Corolla 2018',
                status: 'OPEN'
              )
            ],
            hasNext: false
          );
      final container = ProviderScope.containerOf(key.currentContext!);
      container.invalidate(historyPageProvider(1));
      await tester.pumpAndSettle();
      expect(
          find.bySemanticsLabel(
              'Pastillas de freno delanteras, Toyota Corolla 2018, Abierta'),
          findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      expect(tester.takeException(), isNull);
    });
  }
}
