import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/chat_conversation.dart';
import '../repositories/chat_repository.dart';

class GetConversationDetailsUseCase {
  GetConversationDetailsUseCase(this.repository);
  final ChatRepository repository;
  Future<Either<Failure, ChatConversation>> call(String conversationId) =>
      repository.getConversationDetails(conversationId);
}
