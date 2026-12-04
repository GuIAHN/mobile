import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../repositories/chat_repository.dart';

class ManageRequestSharingUseCase {
  const ManageRequestSharingUseCase(this.repository);

  final ChatRepository repository;

  Future<Either<Failure, Uri>> enable(String requestId) =>
      repository.enableRequestSharing(requestId);

  Future<Either<Failure, void>> revoke(String requestId) =>
      repository.revokeRequestSharing(requestId);
}
