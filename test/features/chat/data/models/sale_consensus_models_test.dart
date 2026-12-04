import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_conversation_model.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_thread_model.dart';
import 'package:guiautomotriz_mobile/core/data/models/sale_case_model.dart';
import 'package:guiautomotriz_mobile/features/purchases/data/models/consumer_purchase_model.dart';

void main() {
  const caseData = {
    'id': 'case',
    'kind': 'STORE_CANCEL_REQUEST',
    'status': 'AWAITING_COUNTERPARTY',
    'openedBy': 'STORE',
    'openedByUserId': 'owner',
    'openedAt': '2026-12-02T12:00:00Z',
    'reasonNote': 'Agotado',
    'responseDeadlineAt': '2026-12-05T12:00:00Z',
  };

  test('parses the case deadline and recognizes each participant', () {
    final saleCase = SaleCaseModel.maybeFromJson(caseData)!;
    expect(saleCase.responseDeadlineAt, DateTime.utc(2026, 12, 5, 12));
    expect(saleCase.reasonNote, 'Agotado');
    expect(saleCase.isAwaitingMyResponse(isStore: false), isTrue);
    expect(saleCase.canWithdraw(isStore: true), isTrue);
    expect(saleCase.canWithdraw(isStore: false), isFalse);
    expect(SaleCaseModel.maybeFromJson(null), isNull);
  });

  test('purchase and chat offer payloads support consensus and legacy shapes',
      () {
    final deadline = DateTime.utc(2026, 12, 6);
    final deliveredMark = DateTime.utc(2026, 12, 4);
    final newFields = {
      'activeCase': caseData,
      'consolidationDeadlineAt': deadline.toIso8601String(),
      'storeMarkedDeliveredAt': deliveredMark.toIso8601String(),
      'deliverySource': 'BUYER',
    };
    const chat = {'id': 'chat', 'offerStatus': 'BOUGHT'};
    const thread = {
      'id': 'thread',
      'title': 'Toyota',
      'lastActivityAt': '2026-12-02T12:00:00Z',
    };
    const purchase = {'searchRequestId': 'request', 'status': 'BOUGHT'};
    final conversation =
        ChatConversationModel.fromJson({...chat, ...newFields});
    final chatThread = ChatThreadModel.fromJson({...thread, ...newFields});
    final consumerPurchase =
        ConsumerPurchaseModel.fromJson({...purchase, ...newFields});
    expect(conversation.consolidationDeadlineAt, deadline);
    expect(chatThread.storeMarkedDeliveredAt, deliveredMark);
    expect(consumerPurchase.deliverySource, 'BUYER');
    expect(conversation.activeCase, chatThread.activeCase);
    expect(chatThread.activeCase, consumerPurchase.activeCase);
    expect(ChatConversationModel.fromJson(chat).activeCase, isNull);
    expect(ChatThreadModel.fromJson(thread).activeCase, isNull);
    expect(ConsumerPurchaseModel.fromJson(purchase).activeCase, isNull);
  });
}
