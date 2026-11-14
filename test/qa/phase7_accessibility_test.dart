import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/offer_details_sheet.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_card.dart';
import '../features/home/presentation/widgets/sprint1_accessibility_test.dart'
    as qa;
import '../features/reports/seller_sales_test.dart' show metricJson;
import 'package:guiautomotriz_mobile/features/reports/data/models/store_dashboard_model.dart';

void main() {
  setUpAll(qa.loadQaFonts);
  for (final size in [const Size(640, 320), const Size(850, 390)]) {
    testWidgets(
        'offer detail remains scrollable and dismissible in landscape $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: true,
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 20)),
                child: child!),
            home: Scaffold(
                body: Builder(
                    builder: (context) => Center(
                        child: TextButton(
                            onPressed: () => OfferDetailsSheet.show(context,
                                details: ChatConversation(
                                    id: 'qa',
                                    threadId: 'r',
                                    participantName: 'Tienda QA',
                                    lastMessage: '',
                                    unreadCount: 0,
                                    lastMessageAt: DateTime.utc(2026, 11, 13),
                                    hasQuote: true,
                                    price: 123456.78,
                                    quantity: 5,
                                    unitPrice: 24691.356,
                                    deliveryCost: 50,
                                    vehicleTitle: 'Chevrolet C-20 2026',
                                    partType: 'OEM',
                                    requestDetails:
                                        'Solicitud de prueba con detalles completos',
                                    offerMessage: 'Nota final de la tienda QA'),
                                itemTitle:
                                    'Repuesto para vehículo con descripción larga'),
                            child: const Text('Ver detalle'))))),
          )));
      await tester.tap(find.text('Ver detalle'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      final scroll = find.descendant(
          of: find.byType(OfferDetailsSheet),
          matching: find.byType(SingleChildScrollView));
      await tester.drag(scroll, const Offset(0, -1800));
      await tester.pumpAndSettle();
      expect(find.text('Nota final de la tienda QA').hitTestable(),
          findsOneWidget);
      final close = find.byTooltip('Cerrar detalle');
      expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(close).bottom, lessThanOrEqualTo(size.height - 20));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await qa.capture(tester, key, 'phase7-detail-landscape-${size.width}');
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(OfferDetailsSheet), findsNothing);
      expect(tester.takeException(), isNull);
    }, semanticsEnabled: true);
    for (final state in ['empty', 'error', 'data']) {
      testWidgets('seller metric $state in landscape $size with large text',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: true,
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 20)),
                child: child!),
            home: Scaffold(
                body: SafeArea(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: SellerSalesCard(
                            metric: state == 'error'
                                ? null
                                : MetricResultModel.fromJson(state == 'empty'
                                    ? metricJson(rows: [])
                                    : metricJson()),
                            onRetry: () {}))))));
        await tester.pumpAndSettle();
        if (state == 'data') {
          await tester.drag(
              find.byType(SingleChildScrollView), const Offset(0, -2200));
          await tester.pumpAndSettle();
          expect(find.text('Tienda').hitTestable(), findsOneWidget);
        }
        if (state == 'error') {
          await tester.ensureVisible(find.text('Actualizar'));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        }
        expect(tester.takeException(), isNull);
      }, semanticsEnabled: true);
    }
  }
}
