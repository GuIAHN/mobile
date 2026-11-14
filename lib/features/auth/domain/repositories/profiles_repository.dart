import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../entities/store_coverage_config.dart';
import '../../../../core/domain/entities/user.dart';

abstract class ProfilesRepository {
  Future<Either<Failure, AccountProfiles>> getProfiles();
  Future<Either<Failure, AccountProfiles>> addWorkshop(
      {String? description, List<String> specialtyIds = const []});
  Future<Either<Failure, AccountProfiles>> addStore(
      {required String address,
      required bool hasDelivery,
      required StoreCoverageConfig coverage});
  Future<Either<Failure, User>> switchProfile(UserRole profile, String userId);
  Future<Either<Failure, User>> synchronizeProfile(String userId);
}
