import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../entities/second_profile_draft.dart';
import '../repositories/profiles_repository.dart';

class CreateSecondProfileUseCase {
  CreateSecondProfileUseCase(this.repository);
  final ProfilesRepository repository;
  Future<Either<Failure, AccountProfiles>> call(
      SecondProfileDraft draft) async {
    final invalid = draft.validationFailure;
    if (invalid != null) return Left(invalid);
    // A timeout can follow a committed creation. Read first to make a manual
    // retry safe; uniqueness and account authorization remain server rules.
    final summary = await repository.getProfiles();
    return summary.fold((failure) async => Left(failure), (profiles) async {
      if (profiles.has(draft.target)) return Right(profiles);
      if (draft.target.isWorkshop
          ? profiles.storeId == null
          : profiles.workshopId == null) {
        return const Left(ValidationFailure(
            message: 'Tu cuenta no dispone del perfil de negocio requerido.'));
      }
      final result = await (draft.target.isWorkshop
          ? repository.addWorkshop(
              description: draft.description.trim(),
              specialtyIds: draft.specialtyIds)
          : repository.addStore(
              address: draft.address.trim(),
              hasDelivery: draft.hasDelivery,
              coverage: draft.coverage!));
      return result.fold(
          (failure) => Left(failure),
          (created) => created.has(draft.target)
              ? Right(created)
              : const Left(UnexpectedFailure()));
    });
  }
}
