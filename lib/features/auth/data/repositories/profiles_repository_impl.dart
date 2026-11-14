import 'package:dartz/dartz.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../../domain/entities/store_coverage_config.dart';
import '../../../../core/domain/entities/user.dart';
import '../../domain/repositories/profiles_repository.dart';
import '../datasources/profiles_remote_datasource.dart';

class ProfilesRepositoryImpl implements ProfilesRepository {
  ProfilesRepositoryImpl(this.remoteDataSource);
  final ProfilesRemoteDataSource remoteDataSource;
  Future<Either<Failure, T>> _read<T>(Future<T> Function() operation,
      {bool creating = false}) async {
    try {
      return Right(await operation());
    } catch (error) {
      final failure = ErrorMapper.map(error);
      if (creating && failure.code == 409) {
        return const Left(ServerFailure(
          code: 409,
          message:
              'No pudimos confirmar la creación. Reintenta para consultar el estado del perfil.',
        ));
      }
      return Left(failure);
    }
  }

  @override
  Future<Either<Failure, AccountProfiles>> getProfiles() =>
      _read(remoteDataSource.getProfiles);
  @override
  Future<Either<Failure, AccountProfiles>> addWorkshop(
          {String? description, List<String> specialtyIds = const []}) =>
      _read(
          () => remoteDataSource.addWorkshop(
              description: description, specialtyIds: specialtyIds),
          creating: true);
  @override
  Future<Either<Failure, AccountProfiles>> addStore(
          {required String address,
          required bool hasDelivery,
          required StoreCoverageConfig coverage}) =>
      _read(
          () => remoteDataSource.addStore(
              address: address, hasDelivery: hasDelivery, coverage: coverage),
          creating: true);
  @override
  Future<Either<Failure, User>> switchProfile(
          UserRole profile, String userId) =>
      _read(() => remoteDataSource.switchProfile(profile, userId));
  @override
  Future<Either<Failure, User>> synchronizeProfile(String userId) =>
      _read(() => remoteDataSource.synchronizeProfile(userId));
}
