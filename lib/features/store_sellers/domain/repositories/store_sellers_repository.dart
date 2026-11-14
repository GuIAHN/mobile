import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
import '../entities/seller_owner.dart';

abstract class StoreSellersRepository {
  Future<Either<Failure, List<StoreSeller>>> list();
  Future<Either<Failure, StoreSeller>> save(String name, {String? id});
  Future<Either<Failure, void>> remove(String id);
  Future<Either<Failure, void>> assign(String offerId, String? sellerId);
  Future<Either<Failure, String?>> selected(SellerOwner owner);
  Future<Either<Failure, void>> select(SellerOwner owner, String? sellerId);
}
