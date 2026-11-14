import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
import '../repositories/store_sellers_repository.dart';

class SaveStoreSellerUseCase {
  SaveStoreSellerUseCase(this.repository);
  final StoreSellersRepository repository;
  Future<Either<Failure, StoreSeller>> call(String name, {String? id}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.runes.length > 60) {
      return Future.value(const Left(ValidationFailure(
          message: 'Escribe un nombre de 1 a 60 caracteres.')));
    }
    return repository.save(trimmed, id: id);
  }
}
