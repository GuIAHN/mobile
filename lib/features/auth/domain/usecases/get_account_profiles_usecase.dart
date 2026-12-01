import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../repositories/profiles_repository.dart';

class GetAccountProfilesUseCase {
  GetAccountProfilesUseCase(this.repository);
  final ProfilesRepository repository;
  Future<Either<Failure, AccountProfiles>> call() => repository.getProfiles();
}
