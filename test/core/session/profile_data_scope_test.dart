import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/notifications/notification_provider.dart';
import 'package:guiautomotriz_mobile/core/notifications/notification_type.dart';
import 'package:guiautomotriz_mobile/core/providers/current_user_provider.dart';
import 'package:guiautomotriz_mobile/core/services/socket_service.dart';
import 'package:guiautomotriz_mobile/core/session/profile_generation_provider.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_thread.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_threads_result.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/get_chat_threads_usecase.dart';
import 'package:guiautomotriz_mobile/features/chat/presentation/providers/chat_providers.dart';

class _Threads extends Mock implements GetChatThreadsUseCase {}

class _Socket extends Mock implements SocketService {}

void main() {
  test(
      'fresh profile scope has no old private data/filter, preserves account notifications and ignores late responses',
      () async {
    final useCase = _Threads();
    final socket = _Socket();
    when(() => socket.onOfferUpdated).thenAnswer((_) => const Stream.empty());
    when(() => socket.onSearchMatched).thenAnswer((_) => const Stream.empty());
    when(() => socket.onNotification).thenAnswer((_) => const Stream.empty());
    when(() => socket.onReconnect).thenAnswer((_) => const Stream.empty());
    var pending = Completer<Either<Failure, ChatThreadsResult>>();
    when(() => useCase(
            role: UserRole.consumer, statusFilter: any(named: 'statusFilter')))
        .thenAnswer((_) => pending.future);
    final root = ProviderContainer(overrides: [
      currentRoleProvider.overrideWithValue(UserRole.consumer),
      currentUserProvider.overrideWithValue(null),
      socketServiceProvider.overrideWithValue(socket),
      getChatThreadsUseCaseProvider.overrideWithValue(useCase),
    ]);
    addTearDown(root.dispose);
    final first = ProviderContainer(
        parent: root,
        overrides: [profileGenerationProvider.overrideWithValue(1)]);
    final firstSub = first.listen(consumerRequestsProvider, (_, __) {});
    first.read(consumerStatusFilterProvider.notifier).state = 'BOUGHT';
    await pumpEventQueue();
    root
        .read(notificationProvider.notifier)
        .show(type: NotificationType.info, message: 'Compartida');
    final old = pending;
    firstSub.close();
    first.dispose();
    pending = Completer<Either<Failure, ChatThreadsResult>>();
    final second = ProviderContainer(
        parent: root,
        overrides: [profileGenerationProvider.overrideWithValue(2)]);
    addTearDown(second.dispose);
    second.listen(consumerRequestsProvider, (_, __) {});
    expect(second.read(consumerStatusFilterProvider), 'ALL');
    expect(second.read(consumerRequestsProvider).isLoading, isTrue);
    expect(second.read(consumerRequestsProvider).valueOrNull, isNull);
    expect(
        identical(second.read(notificationProvider.notifier),
            root.read(notificationProvider.notifier)),
        isTrue);
    expect(second.read(notificationProvider).single.message, 'Compartida');
    old.complete(const Right(ChatThreadsResult(threads: [])));
    await pumpEventQueue();
    expect(second.read(consumerRequestsProvider).isLoading, isTrue);
    pending.complete(const Right(ChatThreadsResult(threads: <ChatThread>[])));
    expect(
        (await second.read(consumerRequestsProvider.future)).threads, isEmpty);
  });
}
