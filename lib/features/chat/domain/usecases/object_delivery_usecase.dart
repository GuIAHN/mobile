import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class ObjectDeliveryUseCase {
  final ChatRepository repository;

  ObjectDeliveryUseCase(this.repository);

  Future<Either<Failure, void>> call(String offerId, {String? note}) {
    return repository.objectDelivery(offerId, note: note);
  }
}
