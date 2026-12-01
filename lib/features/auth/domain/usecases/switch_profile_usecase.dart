import 'package:dartz/dartz.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/user.dart';
import '../repositories/profiles_repository.dart';

class SwitchProfileUseCase {
  SwitchProfileUseCase(this.repository);
  final ProfilesRepository repository;
  Future<Either<Failure, User>> call(UserRole profile, String userId) =>
      repository.switchProfile(profile, userId);
}
