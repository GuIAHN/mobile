import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class BuyOfferUseCase {
  final ChatRepository repository;

  BuyOfferUseCase(this.repository);

  Future<Either<Failure, void>> call(String offerId,
      {required double expectedTotal}) {
    if (!expectedTotal.isFinite || expectedTotal < 0) {
      return Future.value(const Left(ValidationFailure(
          message: 'No pudimos verificar el total. Actualiza la oferta.')));
    }
    return repository.buyOffer(offerId, expectedTotal: expectedTotal);
  }
}
