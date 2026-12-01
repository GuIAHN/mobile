import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/auth_repository.dart';

class RemoveDeviceTokenUseCase {
  RemoveDeviceTokenUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, void>> call(String token) =>
      repository.removeDeviceToken(token);
}
