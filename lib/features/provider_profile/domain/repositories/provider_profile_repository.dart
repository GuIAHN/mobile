import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/specialty.dart';
import '../../../../core/domain/entities/user.dart';
import '../entities/appointment_contact.dart';
import '../entities/store_catalog.dart';

abstract class ProviderProfileRepository {
  Future<Either<Failure, AppointmentContact>> getAppointmentContact(User user);

  Future<Either<Failure, List<Specialty>>> getOwnSpecialties();

  Future<Either<Failure, List<Specialty>>> updateOwnSpecialties(
    List<String> specialtyIds,
  );

  Future<Either<Failure, StoreCatalog>> getOwnCatalog();
}
