import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/user.dart';
import '../repositories/auth_repository.dart';

class SocialLoginUseCase {
  SocialLoginUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, User>> call({
    required String idToken,
    required String provider,
  }) =>
      repository.socialLogin(idToken: idToken, provider: provider);
}
