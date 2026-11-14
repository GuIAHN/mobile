import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/seller_owner.dart';
import '../repositories/store_sellers_repository.dart';

class SelectPhoneSellerUseCase {
  SelectPhoneSellerUseCase(this.repository,
      {bool Function(SellerOwner)? isCurrent})
      : isCurrent = isCurrent ?? ((_) => true);
  final bool Function(SellerOwner) isCurrent;
  final StoreSellersRepository repository;
  Future<Either<Failure, void>> call(SellerOwner owner, String? id) async {
    if (id != null) {
      final sellers = await repository.list();
      final failure = sellers.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
      if (!sellers.getOrElse(() => []).any((s) => s.id == id && !s.deleted)) {
        await repository.select(owner, null);
        return const Left(SellerFailure(SellerFailureReason.notAvailable));
      }
    }
    if (!isCurrent(owner)) return const Left(ForbiddenFailure());
    return repository.select(owner, id);
  }
}
