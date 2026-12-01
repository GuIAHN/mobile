import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/entities/chat_conversation.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/repositories/chat_repository.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/get_conversation_profile_usecase.dart';

class _Repository extends Mock implements ChatRepository {}

void main() {
  for (final scenario in [
    (null, 'me', null),
    ('offer', 'me', UserRole.store),
    ('offer', 'someone-else', UserRole.workshop),
  ]) {
    test(
        'conversation ${scenario.$1}, seller ${scenario.$2} selects ${scenario.$3}',
        () async {
      final repository = _Repository();
      when(() => repository.getConversationDetails('chat'))
          .thenAnswer((_) async => Right(ChatConversation(
                id: 'chat',
                threadId: 'thread',
                participantName: 'Cliente',
                lastMessage: '',
                unreadCount: 0,
                lastMessageAt: DateTime(2026),
                offerId: scenario.$1,
                storeUserId: scenario.$2,
              )));
      expect(await GetConversationProfileUseCase(repository)('chat', 'me'),
          Right<Failure, UserRole?>(scenario.$3));
    });
  }
  test('lookup failure does not guess a profile', () async {
    final repository = _Repository();
    when(() => repository.getConversationDetails('chat'))
        .thenAnswer((_) async => const Left(NetworkFailure()));
    expect(await GetConversationProfileUseCase(repository)('chat', 'me'),
        const Left<Failure, UserRole?>(NetworkFailure()));
  });
}
