import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/user.dart';
import '../repositories/profiles_repository.dart';

class SynchronizeProfileUseCase {
  SynchronizeProfileUseCase(this.repository);
  final ProfilesRepository repository;
  Future<Either<Failure, User>> call(String userId) =>
      repository.synchronizeProfile(userId);
}
