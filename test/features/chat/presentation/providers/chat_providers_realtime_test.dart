import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_message.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_threads_result.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/get_chat_threads_usecase.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/get_request_detail_usecase.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockSocketService extends Mock implements SocketService {}

class _MockGetChatThreadsUseCase extends Mock
    implements GetChatThreadsUseCase {}

class _MockGetRequestDetailUseCase extends Mock
    implements GetRequestDetailUseCase {}

void main() {
  test('request detail ignores the stale store list filter', () async {
    final socket = _MockSocketService();
    final getDetail = _MockGetRequestDetailUseCase();
    final reconnected = StreamController<void>.broadcast();
    final matched = StreamController<Map<String, dynamic>>.broadcast();
    final offers = StreamController<Map<String, dynamic>>.broadcast();
    final messages = StreamController<Map<String, dynamic>>.broadcast();
    final notifications = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(reconnected.close);
    addTearDown(matched.close);
    addTearDown(offers.close);
    addTearDown(messages.close);
    addTearDown(notifications.close);

    when(() => socket.onReconnect).thenAnswer((_) => reconnected.stream);
    when(() => socket.onSearchMatched).thenAnswer((_) => matched.stream);
    when(() => socket.onOfferUpdated).thenAnswer((_) => offers.stream);
    when(() => socket.onMessage).thenAnswer((_) => messages.stream);
    when(() => socket.onNotification).thenAnswer((_) => notifications.stream);

    final request = ChatThread(
      id: 'request-1',
      title: 'Audi 80',
      requestType: ServiceType.spareParts,
      unreadCount: 0,
      conversationCount: 0,
      lastActivityAt: DateTime.utc(2026, 9, 3),
      matchState: 'PENDING',
    );
    when(
      () => getDetail('request-1', role: UserRole.store),
    ).thenAnswer((_) async => Right(request));

    final container = ProviderContainer(
      overrides: [
        socketServiceProvider.overrideWithValue(socket),
        getRequestDetailUseCaseProvider.overrideWithValue(getDetail),
      ],
    );
    addTearDown(container.dispose);
    container.read(storeStatusFilterProvider.notifier).state = 'DELIVERED';

    final result = await container.read(
      requestDetailProvider((
        requestId: 'request-1',
        role: UserRole.store,
      )).future,
    );

    expect(result, request);
    expect(container.read(storeStatusFilterProvider), 'DELIVERED');
    verify(() => getDetail('request-1', role: UserRole.store)).called(1);
  });

  for (final type in ['offer.request_changed', 'offer.updated']) {
    test('$type invalidates the request detail in foreground and on a push tap',
        () async {
      final socket = _MockSocketService();
      final usecase = _MockGetRequestDetailUseCase();
      final notifications = StreamController<Map<String, dynamic>>.broadcast();
      addTearDown(notifications.close);
      when(() => socket.onSearchMatched)
          .thenAnswer((_) => const Stream.empty());
      when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
      when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());
      when(() => socket.onNotification).thenAnswer((_) => notifications.stream);
      var reads = 0;
      when(() => usecase('request', role: UserRole.store))
          .thenAnswer((_) async {
        reads++;
        return Right(ChatThread(
            id: 'request',
            title: 'Repuesto',
            requestType: ServiceType.spareParts,
            unreadCount: 0,
            conversationCount: 1,
            lastActivityAt: DateTime.utc(2026),
            contentVersion: reads));
      });
      final container = ProviderContainer(overrides: [
        socketServiceProvider.overrideWithValue(socket),
        getRequestDetailUseCaseProvider.overrideWithValue(usecase)
      ]);
      addTearDown(container.dispose);
      final provider =
          requestDetailProvider((requestId: 'request', role: UserRole.store));
      final subscription = container.listen(provider, (_, __) {});
      addTearDown(subscription.close);
      expect((await container.read(provider.future))!.contentVersion, 1);
      notifications.add({
        'tipo': type,
        'data': {'searchRequestId': 'request'}
      });
      await Future<void>.delayed(Duration.zero);
      expect((await container.read(provider.future))!.contentVersion, 2);
      container.read(refreshOfferNotificationProvider)(type);
      expect((await container.read(provider.future))!.contentVersion, 3);
    });
  }

  test('hides a delivered chat when its review was handled locally', () async {
    ChatConversation conversation({
      required String id,
      required String status,
      bool hasReviewed = false,
    }) =>
        ChatConversation(
          id: id,
          threadId: 'request-$id',
          participantName: 'Tienda',
          lastMessage: 'Pedido entregado',
          unreadCount: 0,
          lastMessageAt: DateTime.utc(2026, 8, 28),
          offerStatus: status,
          hasReviewed: hasReviewed,
        );

    final visible = await filterVisibleChatConversations(
      [
        conversation(id: 'handled', status: 'DELIVERED'),
        conversation(id: 'pending', status: 'DELIVERED'),
        conversation(id: 'active', status: 'BOUGHT'),
      ],
      hasHandledReview: (id) async => id == 'handled',
    );

    expect(visible.map((item) => item.id), ['pending', 'active']);
  });

  test('hydrates authorship only for the exact current preview', () {
    final timestamp = DateTime.parse('2026-08-20T12:00:00.000Z');
    final conversation = ChatConversation(
      id: 'conversation-1',
      threadId: 'DIRECT',
      participantName: 'Repuestos Central',
      lastMessage: 'Mensaje leído',
      unreadCount: 0,
      lastMessageAt: timestamp,
    );
    ChatMessage latest({String content = 'Mensaje leído'}) => ChatMessage(
          id: 'message-1',
          conversationId: 'conversation-1',
          senderId: 'consumer-user',
          senderName: 'Carlos',
          isFromMe: true,
          content: content,
          createdAt: timestamp,
          isRead: true,
        );

    final hydrated = applyLatestMessageAuthorship(conversation, latest());
    final stale = applyLatestMessageAuthorship(
      conversation,
      latest(content: 'Mensaje anterior'),
    );

    expect(hydrated.lastMessageIsFromMe, isTrue);
    expect(hydrated.unreadCount, 0);
    expect(stale.lastMessageIsFromMe, isNull);
  });

  test('store sales refresh automatically after the socket reconnects',
      () async {
    final socket = _MockSocketService();
    final getThreads = _MockGetChatThreadsUseCase();
    final reconnected = StreamController<void>.broadcast();
    final matched = StreamController<Map<String, dynamic>>.broadcast();
    final offers = StreamController<Map<String, dynamic>>.broadcast();
    final messages = StreamController<Map<String, dynamic>>.broadcast();
    final notifications = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(reconnected.close);
    addTearDown(matched.close);
    addTearDown(offers.close);
    addTearDown(messages.close);
    addTearDown(notifications.close);

    when(() => socket.onReconnect).thenAnswer((_) => reconnected.stream);
    when(() => socket.onSearchMatched).thenAnswer((_) => matched.stream);
    when(() => socket.onOfferUpdated).thenAnswer((_) => offers.stream);
    when(() => socket.onMessage).thenAnswer((_) => messages.stream);
    when(() => socket.onNotification).thenAnswer((_) => notifications.stream);
    when(
      () => getThreads(
        role: UserRole.store,
        statusFilter: 'TO_ANSWER',
      ),
    ).thenAnswer(
      (_) async => const Right(
        ChatThreadsResult(threads: []),
      ),
    );

    final container = ProviderContainer(
      overrides: [
        socketServiceProvider.overrideWithValue(socket),
        getChatThreadsUseCaseProvider.overrideWithValue(getThreads),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      storeSalesRequestsProvider,
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    await container.read(storeSalesRequestsProvider.future);
    verify(
      () => getThreads(
        role: UserRole.store,
        statusFilter: 'TO_ANSWER',
      ),
    ).called(1);

    reconnected.add(null);
    await pumpEventQueue();
    await container.read(storeSalesRequestsProvider.future);

    verify(
      () => getThreads(
        role: UserRole.store,
        statusFilter: 'TO_ANSWER',
      ),
    ).called(1);
  });

  test('store request counts refresh after an offer status event', () async {
    final socket = _MockSocketService();
    final getThreads = _MockGetChatThreadsUseCase();
    final reconnected = StreamController<void>.broadcast();
    final matched = StreamController<Map<String, dynamic>>.broadcast();
    final offers = StreamController<Map<String, dynamic>>.broadcast();
    final messages = StreamController<Map<String, dynamic>>.broadcast();
    final notifications = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(reconnected.close);
    addTearDown(matched.close);
    addTearDown(offers.close);
    addTearDown(messages.close);
    addTearDown(notifications.close);

    when(() => socket.onReconnect).thenAnswer((_) => reconnected.stream);
    when(() => socket.onSearchMatched).thenAnswer((_) => matched.stream);
    when(() => socket.onOfferUpdated).thenAnswer((_) => offers.stream);
    when(() => socket.onMessage).thenAnswer((_) => messages.stream);
    when(() => socket.onNotification).thenAnswer((_) => notifications.stream);

    var fetchCount = 0;
    when(
      () => getThreads(
        role: UserRole.store,
        statusFilter: 'TO_ANSWER',
      ),
    ).thenAnswer((_) async {
      fetchCount += 1;
      return Right(
        ChatThreadsResult(
          threads: const [],
          counts: {'toDeliver': fetchCount == 1 ? 0 : 1},
        ),
      );
    });

    final container = ProviderContainer(
      overrides: [
        socketServiceProvider.overrideWithValue(socket),
        getChatThreadsUseCaseProvider.overrideWithValue(getThreads),
      ],
    );
    addTearDown(container.dispose);
    final provider = storeRequestsByStatusProvider('TO_ANSWER');
    final subscription = container.listen(
      provider,
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    final initial = await container.read(provider.future);
    expect(initial.counts['toDeliver'], 0);

    offers.add(const {
      'offerId': 'offer-1',
      'status': 'BOUGHT',
    });
    await pumpEventQueue();

    final refreshed = await container.read(provider.future);
    expect(refreshed.counts['toDeliver'], 1);
    expect(fetchCount, 2);
  });

  test(
      'consumer requests stay loaded while only the matching chat card updates',
      () async {
    final socket = _MockSocketService();
    final getThreads = _MockGetChatThreadsUseCase();
    final reconnected = StreamController<void>.broadcast();
    final matched = StreamController<Map<String, dynamic>>.broadcast();
    final offers = StreamController<Map<String, dynamic>>.broadcast();
    final messages = StreamController<Map<String, dynamic>>.broadcast();
    final notifications = StreamController<Map<String, dynamic>>.broadcast();
    addTearDown(reconnected.close);
    addTearDown(matched.close);
    addTearDown(offers.close);
    addTearDown(messages.close);
    addTearDown(notifications.close);

    when(() => socket.onReconnect).thenAnswer((_) => reconnected.stream);
    when(() => socket.onSearchMatched).thenAnswer((_) => matched.stream);
    when(() => socket.onOfferUpdated).thenAnswer((_) => offers.stream);
    when(() => socket.onMessage).thenAnswer((_) => messages.stream);
    when(() => socket.onNotification).thenAnswer((_) => notifications.stream);
    when(
      () => getThreads(
        role: UserRole.consumer,
        statusFilter: 'ALL',
      ),
    ).thenAnswer(
      (_) async => const Right(
        ChatThreadsResult(threads: []),
      ),
    );

    final container = ProviderContainer(
      overrides: [
        socketServiceProvider.overrideWithValue(socket),
        getChatThreadsUseCaseProvider.overrideWithValue(getThreads),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      consumerRequestsProvider,
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    final previewSubscription = container.listen(
      conversationRealtimeUpdateProvider('conversation-1'),
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(previewSubscription.close);

    await container.read(consumerRequestsProvider.future);

    messages.add(const {
      'id': 'message-other',
      'conversationId': 'conversation-2',
      'senderId': 'store-user',
      'content': 'Mensaje de otro chat',
      'read': false,
      'createdAt': '2026-08-20T12:01:00.000Z',
    });
    await pumpEventQueue();

    expect(
      container.read(
        conversationRealtimeUpdateProvider('conversation-1'),
      ),
      isNull,
    );

    messages.add(const {
      'id': 'message-1',
      'conversationId': 'conversation-1',
      'senderId': 'store-user',
      'content': 'Primer mensaje',
      'read': false,
      'createdAt': '2026-08-20T12:02:00.000Z',
    });
    await pumpEventQueue();

    messages.add(const {
      'id': 'message-2',
      'conversationId': 'conversation-1',
      'senderId': 'store-user',
      'content': 'Último mensaje',
      'read': false,
      'createdAt': '2026-08-20T12:03:00.000Z',
    });
    await pumpEventQueue();

    final update = container.read(
      conversationRealtimeUpdateProvider('conversation-1'),
    );
    final resolved = applyRealtimeConversationUpdate(
      ChatConversation(
        id: 'offer-1',
        conversationId: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: 'Mensaje anterior',
        unreadCount: 1,
        lastMessageAt: DateTime.parse('2026-08-20T12:00:00.000Z'),
      ),
      update,
      currentUserId: 'consumer-user',
    );

    expect(resolved.lastMessage, 'Último mensaje');
    expect(resolved.lastMessageIsFromMe, isFalse);
    expect(resolved.unreadCount, 3);
    expect(
      resolved.lastMessageAt,
      DateTime.parse('2026-08-20T12:03:00.000Z'),
    );

    final refreshedReadConversation = applyRealtimeConversationUpdate(
      ChatConversation(
        id: 'offer-1',
        conversationId: 'conversation-1',
        threadId: 'request-1',
        participantName: 'Repuestos Central',
        lastMessage: 'Último mensaje',
        unreadCount: 0,
        lastMessageAt: DateTime.parse('2026-08-20T12:03:00.000Z'),
      ),
      update,
      currentUserId: 'consumer-user',
    );
    expect(refreshedReadConversation.lastMessageIsFromMe, isFalse);
    expect(refreshedReadConversation.unreadCount, 0);

    verify(
      () => getThreads(
        role: UserRole.consumer,
        statusFilter: 'ALL',
      ),
    ).called(1);
  });
}
