import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/user.dart';
import '../entities/store_coverage_config.dart';
import '../repositories/auth_repository.dart';

class RegisterStoreUseCase {
  RegisterStoreUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, User>> call({
    required String email,
    String? password,
    required String name,
    required String phone,
    required double latitude,
    required double longitude,
    required String address,
    required String rif,
    required StoreCoverageConfig coverage,
    required bool hasDelivery,
    String? idToken,
    String? provider,
    required bool acceptedTerms,
    required String rifPhotoPath,
  }) =>
      repository.registerStore(
          email: email,
          password: password,
          name: name,
          phone: phone,
          latitude: latitude,
          longitude: longitude,
          address: address,
          rif: rif,
          coverage: coverage,
          hasDelivery: hasDelivery,
          idToken: idToken,
          provider: provider,
          acceptedTerms: acceptedTerms,
          rifPhotoPath: rifPhotoPath);
}
