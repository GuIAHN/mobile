import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/auth_repository.dart';

class RequestAccountDeletionUseCase {
  RequestAccountDeletionUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, DateTime>> call({
    String? password,
  }) =>
      repository.requestAccountDeletion(password: password);
}
