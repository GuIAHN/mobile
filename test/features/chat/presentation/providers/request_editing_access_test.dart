import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/service_type.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';

ChatThread request({bool open = true, String? status, bool expired = false}) =>
    ChatThread(
      id: 'r',
      title: 'Solicitud',
      requestType: ServiceType.spareParts,
      unreadCount: 0,
      conversationCount: 1,
      lastActivityAt: DateTime.utc(2026, 11, 14),
      isOpen: open,
      offerStatus: status,
      isExpired: expired,
    );
ChatConversation offer(String status) => ChatConversation(
    id: 'o',
    threadId: 'r',
    participantName: 'Tienda',
    lastMessage: '',
    unreadCount: 0,
    lastMessageAt: DateTime.utc(2026, 11, 14),
    offerStatus: status);

void main() {
  const key = (requestId: 'r', role: UserRole.consumer);
  test('profile disposal never refreshes the next profile or duplicates a buy',
      () async {
    final pending = Completer<Either<Failure, void>>();
    var calls = 0;
    var refreshes = 0;
    final controller = RequestPurchaseController(
        performBuy: (_, __) {
          calls++;
          return pending.future;
        },
        onFinished: (_) => refreshes++);
    final buying =
        controller.buy(requestId: 'r', offerId: 'o', expectedTotal: 55);
    expect(
        (await controller.buy(requestId: 'r', offerId: 'o', expectedTotal: 55))
            .isLeft(),
        isTrue);
    controller.dispose();
    pending.complete(const Right(null));
    await buying;
    expect(calls, 1);
    expect(refreshes, 0);
  });
  test('ambiguous purchase failure refreshes once without resending', () async {
    var calls = 0;
    final refreshed = <String>[];
    final controller = RequestPurchaseController(
        performBuy: (_, __) async {
          calls++;
          return const Left(NetworkFailure());
        },
        onFinished: refreshed.add);
    addTearDown(controller.dispose);
    expect(
        (await controller.buy(requestId: 'r', offerId: 'o', expectedTotal: 55))
            .isLeft(),
        isTrue);
    expect(calls, 1);
    expect(refreshed, ['r']);
  });
  test(
      'request content follows purchase and API reopening independently of quoting',
      () {
    final now = DateTime.utc(2026, 11, 14);
    expect(request(status: 'SENT').canEditRequestAt(now), isTrue);
    expect(request(status: 'BOUGHT').canEditRequestAt(now), isFalse);
    expect(request(status: 'DELIVERED').canEditRequestAt(now), isFalse);
    expect(request(status: 'CANCELLED', open: false).canEditRequestAt(now),
        isFalse);
    expect(
        request(status: 'CANCELLED', open: true).canEditRequestAt(now), isTrue);
    expect(request(expired: true).canEditRequestAt(now), isFalse);
    expect(
        request().canEditRequestAt(now, knownOfferStatuses: ['SENT', 'BOUGHT']),
        isFalse);
    // Reopening the request does not make the cancelled store offer editable.
    expect(request(status: 'CANCELLED', open: true).isEditableAt(now), isFalse);
  });
  test(
      'fresh comparison locks a stale OPEN request as soon as a purchase appears',
      () async {
    var offers = Future.value([offer('SENT')]);
    final container = ProviderContainer(overrides: [
      requestDetailProvider(key).overrideWith((ref) async => request()),
      chatConversationsProvider('r').overrideWith((ref) => offers),
    ]);
    addTearDown(container.dispose);
    final sub =
        container.listen(requestEditingEnabledProvider(key), (_, __) {});
    addTearDown(sub.close);
    await container.read(requestDetailProvider(key).future);
    await container.read(chatConversationsProvider('r').future);
    expect(container.read(requestEditingEnabledProvider(key)), isTrue);
    final pending = Completer<List<ChatConversation>>();
    offers = pending.future;
    container.invalidate(chatConversationsProvider('r'));
    await container.pump();
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    pending.complete([offer('BOUGHT')]);
    await container.read(chatConversationsProvider('r').future);
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
  });
  test('retained request data cannot enable editing during a failed refresh',
      () async {
    Future<ChatThread?> data = Future.value(request());
    final container = ProviderContainer(overrides: [
      requestDetailProvider(key).overrideWith((ref) => data),
      chatConversationsProvider('r').overrideWith((ref) async => []),
    ]);
    addTearDown(container.dispose);
    final sub =
        container.listen(requestEditingEnabledProvider(key), (_, __) {});
    addTearDown(sub.close);
    await container.read(requestDetailProvider(key).future);
    await container.read(chatConversationsProvider('r').future);
    expect(container.read(requestEditingEnabledProvider(key)), isTrue);
    final pending = Completer<ChatThread?>();
    data = pending.future;
    container.invalidate(requestDetailProvider(key));
    await container.pump();
    expect(container.read(requestDetailProvider(key)).valueOrNull, isNotNull);
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    pending.completeError(Exception('Sin conexión'));
    await expectLater(
        container.read(requestDetailProvider(key).future), throwsException);
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
    data = Future.value(request(status: 'BOUGHT', open: false));
    container.invalidate(requestDetailProvider(key));
    await container.read(requestDetailProvider(key).future);
    expect(container.read(requestEditingEnabledProvider(key)), isFalse);
  });
}
