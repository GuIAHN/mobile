import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/seller_owner.dart';
import '../repositories/store_sellers_repository.dart';

class RemoveStoreSellerUseCase {
  RemoveStoreSellerUseCase(this.repository);
  final StoreSellersRepository repository;
  Future<Either<Failure, void>> call(SellerOwner owner, String id) async {
    final result = await repository.remove(id);
    if (result.isRight()) {
      final selected = await repository.selected(owner);
      final failure = selected.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
      if (selected.getOrElse(() => null) == id) {
        return repository.select(owner, null);
      }
    }
    return result;
  }
}
