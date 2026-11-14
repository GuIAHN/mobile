import 'package:dartz/dartz.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

/// Direct conversations belong to the account, so they require no role switch.
class GetConversationProfileUseCase {
  GetConversationProfileUseCase(this.repository);
  final ChatRepository repository;

  Future<Either<Failure, UserRole?>> call(
      String conversationId, String currentUserId) async {
    final result = await repository.getConversationDetails(conversationId);
    return result.map((chat) => chat.offerId == null
        ? null
        : chat.storeUserId == currentUserId
            ? UserRole.store
            : UserRole.workshop);
  }
}
