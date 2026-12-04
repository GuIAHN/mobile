import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/sale_case.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/widgets/sale_consensus_banner.dart';

void main() {
  final deadline = DateTime.utc(2026, 12, 6);

  SaleCase makeCase(String kind, {String status = 'AWAITING_COUNTERPARTY'}) =>
      SaleCase(
        id: 'case',
        kind: kind,
        openedBy: kind == 'STORE_CANCEL_REQUEST' ? 'STORE' : 'BUYER',
        openedByUserId: 'initiator',
        openedAt: DateTime.utc(2026, 12, 3),
        responseDeadlineAt: deadline,
        status: status,
        reasonNote: 'Falta confirmar el repuesto',
      );

  Future<void> show(
    WidgetTester tester, {
    bool isStore = false,
    bool marked = false,
    bool busy = false,
    double textScale = 1,
    SaleCase? saleCase,
    ValueChanged<String>? onAction,
  }) =>
      tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Center(
              child: SingleChildScrollView(
                  child: SizedBox(
                      width: textScale > 1 ? 320 : 440,
                      child: SaleConsensusBanner(
                        details: ChatConversation(
                          id: 'conversation',
                          threadId: 'request',
                          participantName: 'Tienda',
                          lastMessage: '',
                          lastMessageAt: null,
                          unreadCount: 0,
                          offerStatus: 'BOUGHT',
                          consolidationDeadlineAt: deadline,
                          storeMarkedDeliveredAt:
                              marked ? DateTime.utc(2026, 12, 4) : null,
                          activeCase: saleCase,
                        ),
                        isStore: isStore,
                        busy: busy,
                        submitting: busy,
                        onRequestCancellation: () => onAction?.call('request'),
                        onConfirmReceipt: () => onAction?.call('confirm'),
                        onMarkDelivered: () => onAction?.call('deliver'),
                        onObjectDelivery: () => onAction?.call('object'),
                        onWithdraw: () => onAction?.call('withdraw'),
                        onRespond: onAction,
                      ))),
            ),
          ),
        ),
      ));

  testWidgets('buyer and store can act on an unconfirmed purchase',
      (tester) async {
    final actions = <String>[];
    await show(tester, onAction: actions.add);
    await tester.tap(find.text('Ya recibí mi repuesto'));
    await tester.tap(find.text('Solicitar cancelación'));
    await show(tester, isStore: true, onAction: actions.add);
    await tester.tap(find.text('Marcar como entregado'));
    expect(actions, ['confirm', 'request', 'deliver']);
  });

  testWidgets(
      'store mark lets the buyer accept or object and the store see the deadline',
      (tester) async {
    final actions = <String>[];
    await show(tester, marked: true, onAction: actions.add);
    await tester.tap(find.text('Sí, lo recibí'));
    await tester.tap(find.text('No lo recibí'));
    expect(actions, ['confirm', 'object']);
    await show(tester, marked: true, isStore: true);
    expect(find.textContaining('48 horas'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  for (final storeOpened in [true, false]) {
    testWidgets(
        'pending case actions are limited to each role (store opened: $storeOpened)',
        (tester) async {
      final saleCase = makeCase(
          storeOpened ? 'STORE_CANCEL_REQUEST' : 'BUYER_CANCEL_REQUEST');
      final actions = <String>[];
      await show(tester,
          saleCase: saleCase, isStore: !storeOpened, onAction: actions.add);
      expect(find.text('Falta confirmar el repuesto'), findsOneWidget);
      final accept = find.byKey(const Key('consensus-accept'));
      expect(tester.getSize(accept).height, greaterThanOrEqualTo(48));
      await tester.tap(accept);
      await tester.tap(find.byKey(const Key('consensus-reject')));
      await show(tester,
          saleCase: saleCase, isStore: storeOpened, onAction: actions.add);
      expect(find.byKey(const Key('consensus-accept')), findsNothing);
      await tester.tap(find.text('Retirar solicitud'));
      expect(actions, ['ACCEPT', 'REJECT', 'withdraw']);
    });
  }

  testWidgets('escalation is read-only and long actions wrap while submitting',
      (tester) async {
    await show(tester,
        saleCase: makeCase('DELIVERY_OBJECTION', status: 'ESCALATED_TO_ADMIN'));
    expect(find.text('En revisión por soporte'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    await show(tester,
        textScale: 2, busy: true, saleCase: makeCase('STORE_CANCEL_REQUEST'));
    expect(tester.takeException(), isNull);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull);
  });
}
