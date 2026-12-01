import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/store_sellers_repository.dart';

class AssignOfferSellerUseCase {
  AssignOfferSellerUseCase(this.repository);
  final StoreSellersRepository repository;
  Future<Either<Failure, void>> call(String offerId, String? sellerId) =>
      repository.assign(offerId, sellerId);
}
