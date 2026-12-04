import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class WithdrawCancellationRequestUseCase {
  final ChatRepository repository;

  WithdrawCancellationRequestUseCase(this.repository);

  Future<Either<Failure, void>> call(String offerId) {
    return repository.withdrawCancellationRequest(offerId);
  }
}
