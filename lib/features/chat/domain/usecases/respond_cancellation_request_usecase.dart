import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class RespondCancellationRequestUseCase {
  final ChatRepository repository;

  RespondCancellationRequestUseCase(this.repository);

  Future<Either<Failure, void>> call(
    String offerId, {
    required String action,
    String? note,
  }) {
    return repository.respondToCancellationRequest(
      offerId,
      action: action,
      note: note,
    );
  }
}
