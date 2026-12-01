import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/api_endpoints.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/theme/app_theme.dart';
import 'package:guiautomotriz_mobile/features/reports/data/datasources/reports_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/reports/data/models/store_dashboard_model.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/seller_sales_card.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/store_dashboard_view.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/providers/reports_provider.dart';
import '../home/presentation/widgets/sprint1_accessibility_test.dart' as qa;

class Client extends Mock implements DioClient {}

Map<String, dynamic> metricJson(
        {List<dynamic>? rows,
        String unit = 'currency_usd',
        String availability = 'AVAILABLE'}) =>
    {
      'id': 'M-T14',
      'title': 'Ventas por vendedor',
      'unit': unit,
      'availability': availability,
      'payload': {
        'viz': 'status_table',
        'rows': rows ??
            [
              {
                'sellerId': 'ana',
                'seller': 'Ana María Rodríguez · Repuestos y accesorios',
                'sales': 4,
                'amount': 1200.50,
                'share': 60.0
              },
              {
                'sellerId': 'old',
                'seller': 'José (eliminado)',
                'sales': 2,
                'amount': 500.25,
                'share': 25.0
              },
              {
                'sellerId': 'zero',
                'seller': 'María',
                'sales': 0,
                'amount': 0,
                'share': 0
              },
              {
                'sellerId': null,
                'seller': 'Sin vendedor',
                'sales': 1,
                'amount': 300,
                'share': 15.0
              },
            ]
      }
    };
void main() {
  setUpAll(qa.loadQaFonts);
  test(
      'reads server order, labels, zero sellers and percentages without recomputing',
      () {
    final data = metricJson();
    ((data['payload'] as Map)['rows'] as List).first['share'] = 42.5;
    final metric = MetricResultModel.fromJson(data);
    final rows = metric.sellerSales!.rows;
    expect(rows.map((r) => r.sellerId), ['ana', 'old', 'zero', null]);
    expect(rows[1].seller, 'José (eliminado)');
    expect(rows[2].sales, 0);
    expect(rows.first.amount, 1200.50);
    expect(rows.first.share,
        42.5); // intentionally not recalculated from these amounts
    expect(() => rows.add(rows.first), throwsUnsupportedError);
  });
  test(
      'supports numeric strings and empty/zero periods without inventing sales',
      () {
    final metric = MetricResultModel.fromJson(metricJson(rows: [
      {
        'sellerId': null,
        'seller': 'Sin vendedor',
        'sales': '0',
        'amount': '0.00',
        'share': '0'
      }
    ]));
    expect(metric.sellerSales!.hasSales, isFalse);
    expect(metric.sellerSales!.rows.single.amount, 0);
    expect(MetricResultModel.fromJson(metricJson(rows: [])).sellerSales!.rows,
        isEmpty);
  });
  for (final invalid in [
    {'sales': -1},
    {'sales': 1.5},
    {'amount': double.nan},
    {'amount': -1},
    {'share': 101},
    {'share': double.infinity},
    {'seller': ''},
    {'sellerId': 3}
  ]) {
    test(
        'rejects invalid financial row $invalid without publishing partial rows',
        () {
      final json = metricJson();
      final rows = (json['payload'] as Map)['rows'] as List;
      rows[1] = {...rows[1] as Map, ...invalid};
      expect(MetricResultModel.fromJson(json).sellerSales, isNull);
    });
  }
  test('unsupported currency and unavailable/missing payload stay unavailable',
      () {
    expect(
        MetricResultModel.fromJson(metricJson(unit: 'currency_eur'))
            .sellerSales,
        isNull);
    expect(
        MetricResultModel.fromJson(metricJson(availability: 'UNAVAILABLE'))
            .sellerSales,
        isNull);
    expect(
        MetricResultModel.fromJson(const {'id': 'M-T14'}).sellerSales, isNull);
  });
  test('USD amount columns are accepted and other units remain unavailable',
      () {
    final json = metricJson();
    final payload = json['payload'] as Map;
    payload['columns'] = [
      {'key': 'amount', 'unit': 'currency_usd'}
    ];
    expect(MetricResultModel.fromJson(json).sellerSales!.rows.first.amount,
        1200.50);
    (payload['columns'] as List).first['unit'] = 'currency_eur';
    expect(MetricResultModel.fromJson(json).sellerSales, isNull);
  });
  test(
      'dashboard loads M-T14 for the exact requested period and supports older responses',
      () async {
    final client = Client();
    const query = {'from': '2026-11-01', 'to': '2026-11-13'};
    when(() =>
        client.get<Map<String, dynamic>>(ApiEndpoints.storeDashboard,
            queryParameters: query)).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(path: ''), data: {
              'scope': 'STORE',
              'groups': [
                {
                  'panels': [
                    {'id': 'M-T14', 'metric': metricJson()}
                  ]
                }
              ]
            }));
    final dashboard = await ReportsRemoteDataSourceImpl(client)
        .getStoreDashboard(from: query['from'], to: query['to']);
    expect(dashboard.metricById('M-T14')!.sellerSales!.rows, hasLength(4));
    verify(() => client.get<Map<String, dynamic>>(ApiEndpoints.storeDashboard,
        queryParameters: query)).called(1);
    expect(
        DashboardResponseModel.fromJson(const {'groups': []})
            .metricById('M-T14'),
        isNull);
  });
  for (final width in [320.0, 375.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('seller breakdown fits $width with ${scale}x text',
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
                                metric:
                                    MetricResultModel.fromJson(metricJson()),
                                onRetry: () {})))))));
        expect(tester.takeException(), isNull);
        await qa.capture(tester, key, 'phase6-sellers-$width-${scale}x');
        await tester.drag(
            find.byType(SingleChildScrollView), const Offset(0, -1200));
        await tester.pumpAndSettle();
        expect(find.text('Tienda'), findsOneWidget);
        expect(find.textContaining('USD '), findsWidgets);
        expect(tester.takeException(), isNull);
        await qa.capture(tester, key, 'phase6-sellers-bottom-$width-${scale}x');
      });
    }
  }
  testWidgets(
      'missing metric retries and an empty period shows an honest message',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
            body: SellerSalesCard(metric: null, onRetry: () => retries++))));
    await tester.tap(find.text('Actualizar'));
    expect(retries, 1);
    expect(tester.getSize(find.widgetWithText(TextButton, 'Actualizar')).height,
        greaterThanOrEqualTo(48));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
            body: SellerSalesCard(
                metric: MetricResultModel.fromJson(metricJson(rows: [])),
                onRetry: () {}))));
    expect(find.text('No hay vendedores ni ventas para este período.'),
        findsOneWidget);
  });
  testWidgets(
      'store dashboard renders the metric inside the existing period context',
      (tester) async {
    final dashboard = DashboardResponseModel.fromJson({
      'scope': 'STORE',
      'groups': [
        {
          'panels': [
            {'id': 'M-T14', 'metric': metricJson()}
          ]
        }
      ]
    });
    await tester.pumpWidget(ProviderScope(
        overrides: [
          storeDashboardProvider.overrideWith((ref) async => dashboard)
        ],
        child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
                body: SingleChildScrollView(child: StoreDashboardView())))));
    await tester.pumpAndSettle();
    expect(find.text('Ventas por vendedor'), findsOneWidget);
    expect(find.byKey(const Key('seller-sales-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
