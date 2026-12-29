import 'package:dartz/dartz.dart';

import '../../../../core/domain/entities/user.dart';
import '../../../../core/domain/enums/account_status.dart';
import '../../../../core/error/failures.dart';
import '../entities/appointment_contact.dart';
import '../repositories/provider_profile_repository.dart';

class GetAppointmentContactUseCase {
  const GetAppointmentContactUseCase(this._repository);

  final ProviderProfileRepository _repository;

  static bool isEligible(User user) =>
      (user.role.isMechanic || user.role.isWorkshop) &&
      user.approved &&
      user.accountStatus == AccountStatus.active &&
      user.deletionRequestedAt == null;

  Future<Either<Failure, AppointmentContact>> call(User user) async {
    if (!isEligible(user)) return const Left(ForbiddenFailure());
    return _repository.getAppointmentContact(user);
  }
}
