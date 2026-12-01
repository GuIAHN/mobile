import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/chat_message.dart';
import '../repositories/chat_repository.dart';

class GetLatestConversationMessageUseCase {
  GetLatestConversationMessageUseCase(this.repository);
  final ChatRepository repository;
  Future<Either<Failure, ChatMessage?>> call(String conversationId) =>
      repository.getLatestMessage(conversationId);
}
