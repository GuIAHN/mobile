import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
import '../repositories/store_sellers_repository.dart';

class GetStoreSellersUseCase {
  GetStoreSellersUseCase(this.repository);
  final StoreSellersRepository repository;
  Future<Either<Failure, List<StoreSeller>>> call() => repository.list();
}
