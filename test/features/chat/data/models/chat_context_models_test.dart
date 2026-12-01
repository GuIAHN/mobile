import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_conversation_model.dart';
import 'package:guiautomotriz_mobile/features/chat/data/models/chat_thread_model.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';

void main() {
  test(
      'missing, null and malformed message dates never become the current time',
      () {
    for (final value in [null, 'invalid']) {
      final chat = ChatConversationModel.fromJson({
        'id': 'c',
        'lastMessageAt': value,
        'createdAt': '2026-11-01T12:00:00Z',
      });
      expect(chat.lastMessageAt, isNull);
      expect(chat.activityAt, DateTime.utc(2026, 11, 1, 12));
    }
    expect(
        ChatConversationModel.fromJson(const {'id': 'c'}).activityAt, isNull);
  });

  test(
      'conversations sort by known activity with stable ties and unknown dates last',
      () {
    ChatConversation chat(String id, {DateTime? message, DateTime? created}) =>
        ChatConversation(
            id: id,
            threadId: 'r',
            participantName: 'Tienda',
            lastMessage: '',
            unreadCount: 0,
            lastMessageAt: message,
            createdAt: created);
    final recent = DateTime.utc(2026, 11, 2);
    final older = DateTime.utc(2026, 11, 1);
    final chats = [
      chat('unknown'),
      chat('a', created: recent),
      chat('older', message: older),
      chat('b', message: recent)
    ];
    chats.sort(ChatConversation.compareRecent);
    expect(chats.map((c) => c.id), ['b', 'a', 'older', 'unknown']);
  });

  test(
      'the first realtime message replaces a null preview date and counts once',
      () {
    final chat = ChatConversationModel.fromJson(
        const {'id': 'c', 'lastMessageAt': null});
    final timestamp = DateTime.utc(2026, 11, 1);
    final update = ConversationRealtimeUpdate([
      ConversationRealtimeMessage(
          id: 'm',
          senderId: 'store',
          content: 'Hola',
          createdAt: timestamp,
          isRead: false),
    ]);
    final result =
        applyRealtimeConversationUpdate(chat, update, currentUserId: 'buyer');
    expect(result.lastMessageAt, timestamp);
    expect(result.lastMessage, 'Hola');
    expect(result.unreadCount, 1);
    final repeated =
        applyRealtimeConversationUpdate(result, update, currentUserId: 'buyer');
    expect(repeated.unreadCount, 1);
  });

  test('conversation context uses the request ID rather than its offer ID', () {
    final chat = ChatConversationModel.fromJson(const {
      'id': 'conversation',
      'offerId': 'offer',
      'searchRequestId': 'request',
      'hasQuote': true,
      'offerStatus': 'INQUIRY',
    });
    expect(chat.threadId, 'request');
    expect(chat.offerId, 'offer');
    expect(
        chat
            .withRealtimePreview(
                lastMessage: 'Hola',
                lastMessageIsFromMe: false,
                unreadCount: 1,
                lastMessageAt: DateTime.utc(2026))
            .threadId,
        'request');
    expect(ChatConversationModel.fromJson(const {'id': 'direct'}).threadId,
        'DIRECT');
    expect(
        ChatConversationModel.fromJson(
            const {'id': 'legacy', 'offerId': 'offer'}).threadId,
        'offer');
  });

  test('thread model preserves nested catch-all and parent metadata', () {
    final model = ChatThreadModel.fromJson(const {
      'id': 'request-1',
      'title': 'Toyota Corolla',
      'requestType': 'spareParts',
      'createdAt': '2026-09-03T12:00:00.000Z',
      'subcategory': {
        'id': 'frenos-otro',
        'name': 'Nombre administrado',
        'isCatchAll': true,
        'parent': {'id': 'frenos', 'name': 'Frenos'},
      },
    });

    expect(model.subcategoryId, 'frenos-otro');
    expect(model.subcategory, 'Nombre administrado');
    expect(model.subcategoryIsCatchAll, isTrue);
    expect(model.categoryId, 'frenos');
    expect(model.categoryName, 'Frenos');
  });

  test('conversation model keeps legacy responses compatible', () {
    final model = ChatConversationModel.fromJson(const {
      'id': 'conversation-1',
      'subcategoryName': 'Pastillas',
    });

    expect(model.subcategoryName, 'Pastillas');
    expect(model.subcategoryIsCatchAll, isFalse);
    expect(model.categoryId, isNull);
    expect(model.categoryName, isNull);
  });
}
