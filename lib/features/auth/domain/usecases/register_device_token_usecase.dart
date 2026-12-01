import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/auth_repository.dart';

class RegisterDeviceTokenUseCase {
  RegisterDeviceTokenUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, void>> call(String token, {String? deviceOs}) =>
      repository.registerDeviceToken(token, deviceOs: deviceOs);
}
