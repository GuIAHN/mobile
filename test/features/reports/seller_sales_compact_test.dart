import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/reports/data/models/store_dashboard_model.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_card.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_details_sheet.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_presentation.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_row.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart' as qa;
import 'seller_sales_test.dart' show metricJson;

List<Map<String, dynamic>> teamRows() => [
      for (var i = 1; i <= 15; i++)
        {
          'sellerId': 's$i',
          'seller':
              'Vendedor ${i.toString().padLeft(2, '0')}${i == 4 ? ' (eliminado)' : ''}',
          'sales': i == 15 ? 0 : 1,
          'amount': i == 15 ? 0 : 10,
          'share': i == 15 ? 0 : 5,
        },
      {
        'sellerId': null,
        'seller': 'Sin vendedor',
        'sales': 2,
        'amount': 60,
        'share': 30
      },
    ];

void main() {
  setUpAll(qa.loadQaFonts);
  test('store alias is based on missing identity and never changes server data',
      () {
    final rows = teamRows();
    rows.first['seller'] = 'Sin vendedor';
    final sales =
        MetricResultModel.fromJson(metricJson(rows: rows)).sellerSales!;
    expect(SellerSalesPresentation.name(sales.rows.last), 'Tienda');
    expect(SellerSalesPresentation.name(sales.rows.first), 'Sin vendedor');
    final preview = SellerSalesPresentation.preview(sales);
    expect(preview.map((row) => row.sellerId), ['s1', 's2', null]);
    expect(sales.rows, hasLength(16));
    expect(sales.rows.last.seller, 'Sin vendedor');
    expect(preview.last.share, 30);
    expect(preview.last.amount, 60);
    expect(sales.rows.last.sales, 2);
    final noStore = MetricResultModel.fromJson(
            metricJson(rows: teamRows().take(15).toList()))
        .sellerSales!;
    expect(SellerSalesPresentation.preview(noStore).map((row) => row.sellerId),
        ['s1', 's2', 's3']);
  });
  for (final width in [320.0, 375.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('15 sellers stay bounded and searchable at $width / $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 850);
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
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true,
                      padding: const EdgeInsets.only(top: 44, bottom: 34)),
                  child: child!),
              home: Scaffold(
                  body: SafeArea(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: SellerSalesCard(
                              metric: MetricResultModel.fromJson(
                                  metricJson(rows: teamRows())),
                              periodLabel: '15 días',
                              onRetry: () {})))),
            )));
        expect(find.byType(SellerSalesRowView), findsNWidgets(3));
        expect(find.text('Tienda'), findsOneWidget);
        expect(find.text('Sin vendedor'), findsNothing);
        expect(find.text('Vendedor 15'), findsNothing);
        if (scale == 1) {
          expect(
              tester.getSize(find.byKey(const Key('seller-sales-card'))).height,
              lessThan(360));
        }
        await qa.capture(tester, key, 'seller-compact-$width-${scale}x');
        final open = find.byKey(const Key('seller-sales-open-details'));
        await tester.ensureVisible(open);
        expect(tester.getSize(open).height, greaterThanOrEqualTo(48));
        await tester.tap(open);
        await tester.pumpAndSettle();
        final sheet = find.byType(SellerSalesDetailsSheet);
        expect(find.text('Últimos 15 días'), findsOneWidget);
        expect(tester.getTopLeft(sheet).dy, greaterThanOrEqualTo(44));
        await qa.capture(tester, key, 'seller-full-$width-${scale}x');
        final input =
            find.descendant(of: sheet, matching: find.byType(TextField));
        await tester.enterText(input, 'VENDEDOR 15');
        await tester.pumpAndSettle();
        expect(find.descendant(of: sheet, matching: find.text('Vendedor 15')),
            findsOneWidget);
        expect(find.text('0 ventas · 0 %'), findsOneWidget);
        expect(
            find.descendant(
                of: sheet, matching: find.byType(SellerSalesRowView)),
            findsOneWidget);
        await tester.enterText(input, 'eliminado');
        await tester.pumpAndSettle();
        expect(find.text('Vendedor 04 (eliminado)'), findsOneWidget);
        await tester.enterText(input, 'tienda');
        await tester.pumpAndSettle();
        expect(find.descendant(of: sheet, matching: find.text('Tienda')),
            findsOneWidget);
        expect(find.text('2 ventas · 30 %'), findsWidgets);
        await tester.enterText(input, 'no existe');
        await tester.pumpAndSettle();
        expect(find.text('No encontramos ese nombre.'), findsOneWidget);
        await tester.tap(find.byTooltip('Limpiar búsqueda'));
        await tester.pumpAndSettle();
        expect(find.text('No encontramos ese nombre.'), findsNothing);
        // The virtualized list can reach the last store row without expanding Home.
        tester.testTextInput.hide();
        await tester.pumpAndSettle();
        final scroll = find.byKey(const Key('seller-sales-list'));
        await tester.scrollUntilVisible(
            find.descendant(of: sheet, matching: find.text('Tienda')), 400,
            scrollable: find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first);
        await tester.pumpAndSettle();
        expect(
            find
                .descendant(of: sheet, matching: find.text('Tienda'))
                .hitTestable(),
            findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Cerrar desglose'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(find.byType(SellerSalesRowView), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      }, semanticsEnabled: true);
    }
  }
  for (final size in [const Size(375, 812), const Size(850, 390)]) {
    testWidgets('search and close remain accessible with keyboard at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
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
                    padding: const EdgeInsets.only(top: 24, bottom: 20)),
                child: child!),
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => SellerSalesDetailsSheet.show(context,
                            sales: MetricResultModel.fromJson(
                                    metricJson(rows: teamRows()))
                                .sellerSales!,
                            periodLabel: '7 días'),
                        child: const Text('Abrir')))),
          )));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      await tester.enterText(input, 'vendedor 15');
      tester.view.viewInsets =
          FakeViewPadding(bottom: size.height > 500 ? 300 : 140);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await qa.capture(tester, key, 'seller-keyboard-${size.width}');
      final close = find.byTooltip('Cerrar desglose');
      expect(tester.getRect(close).bottom,
          lessThanOrEqualTo(size.height - (size.height > 500 ? 300 : 140)));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('0 ventas · 0 %'));
      await tester.pumpAndSettle();
      expect(find.text('0 ventas · 0 %').hitTestable(), findsOneWidget);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(SellerSalesDetailsSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
