import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/user.dart';
import '../repositories/auth_repository.dart';

class RegisterMechanicUseCase {
  RegisterMechanicUseCase(this.repository);
  final AuthRepository repository;
  Future<Either<Failure, User>> call({
    required String email,
    String? password,
    required String name,
    required String phone,
    required double latitude,
    required double longitude,
    required String description,
    required bool isWorkshop,
    required String identification,
    required List<String> specialtyIds,
    String? idToken,
    String? provider,
    required bool acceptedTerms,
    String? idPhotoPath,
    String? rifPhotoPath,
  }) =>
      repository.registerMechanic(
          email: email,
          password: password,
          name: name,
          phone: phone,
          latitude: latitude,
          longitude: longitude,
          description: description,
          isWorkshop: isWorkshop,
          identification: identification,
          specialtyIds: specialtyIds,
          idToken: idToken,
          provider: provider,
          acceptedTerms: acceptedTerms,
          idPhotoPath: idPhotoPath,
          rifPhotoPath: rifPhotoPath);
}
