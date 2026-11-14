import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class StartChatFromOfferUseCase {
  StartChatFromOfferUseCase(this.repository);
  final ChatRepository repository;
  Future<Either<Failure, String>> call(String offerId) =>
      repository.startChatFromOffer(offerId);
}
