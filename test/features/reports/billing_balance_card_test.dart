import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/reports/data/models/store_dashboard_model.dart';
import 'package:guiautomotriz_mobile/features/reports/presentation/widgets/store_dashboard/billing_balance_card.dart';

void main() {
  test('reads the firm balance and both provisional categories', () {
    final model = StoreBillingBalanceModel.fromJson(const {
      'outstanding': 15,
      'accruing': {'amount': 5, 'salesCount': 1},
      'provisional': {'amount': 22, 'salesCount': 2},
      'disputed': {'amount': 8.5, 'salesCount': 1},
    });
    expect(model.firmAmount, 20);
    expect(model.provisionalAmount, 22);
    expect(model.disputedAmount, 8.5);
    final legacy = StoreBillingBalanceModel.fromJson(const {'outstanding': 15});
    expect(legacy.provisionalAmount, 0);
    expect(legacy.disputedAmount, 0);
  });

  testWidgets('shows both categories even if there is no firm balance',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
              width: 320,
              child: BillingBalanceCard(
                  amount: 0, provisionalAmount: 22, disputedAmount: 8.5)),
        ),
      ),
    ));
    expect(find.text('AL DÍA'), findsOneWidget);
    expect(find.textContaining('Comisión provisional'), findsOneWidget);
    expect(find.textContaining('Comisión en disputa'), findsOneWidget);
    expect(
        find.bySemanticsLabel(
            RegExp(r'Comisión provisional.*Comisión en disputa')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  }, semanticsEnabled: true);
}
