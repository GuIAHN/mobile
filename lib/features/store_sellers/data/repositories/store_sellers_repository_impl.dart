import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/error_mapper.dart';
import '../../domain/entities/seller_owner.dart';
import '../../domain/repositories/store_sellers_repository.dart';
import '../datasources/store_sellers_remote_datasource.dart';
import '../datasources/seller_selection_local_datasource.dart';

class StoreSellersRepositoryImpl implements StoreSellersRepository {
  StoreSellersRepositoryImpl(this.remote, this.local);
  final StoreSellersRemoteDataSource remote;
  final SellerSelectionLocalDataSource local;
  Future<Either<Failure, T>> _run<T>(Future<T> Function() operation) async {
    try {
      return Right(await operation());
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, List<StoreSeller>>> list() => _run(remote.list);
  @override
  Future<Either<Failure, StoreSeller>> save(String name, {String? id}) =>
      _run(() => remote.save(name, id: id));
  @override
  Future<Either<Failure, void>> remove(String id) =>
      _run(() => remote.remove(id));
  @override
  Future<Either<Failure, void>> assign(String offerId, String? sellerId) =>
      _run(() => remote.assign(offerId, sellerId));
  @override
  Future<Either<Failure, String?>> selected(SellerOwner owner) =>
      _run(() => local.read(owner));
  @override
  Future<Either<Failure, void>> select(SellerOwner owner, String? sellerId) =>
      _run(() => local.write(owner, sellerId));
}
