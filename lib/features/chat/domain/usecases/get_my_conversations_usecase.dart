import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/chat_conversation.dart';
import '../repositories/chat_repository.dart';

class GetMyConversationsUseCase {
  GetMyConversationsUseCase(this.repository);
  final ChatRepository repository;
  Future<Either<Failure, List<ChatConversation>>> call(
          {int page = 1, int pageSize = 20}) =>
      repository.getMyConversations(page: page, pageSize: pageSize);
}
