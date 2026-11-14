import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../shared/store_sellers/domain/offer_seller_selection.dart';
import '../entities/seller_owner.dart';
import '../repositories/store_sellers_repository.dart';

class SelectedSellerUseCase implements OfferSellerSelection {
  SelectedSellerUseCase(this.repository, this.owner);
  final StoreSellersRepository repository;
  final Future<SellerOwner?> Function() owner;
  @override
  Future<Either<Failure, SelectedOfferSeller?>> forNewOffer() async {
    try {
      final context = await owner();
      if (context == null) return const Right(null);
      final value = await repository.selected(context);
      return value.map((id) => id == null
          ? null
          : SelectedOfferSeller(context.accountId, context.storeId, id));
    } on Failure catch (failure) {
      return Left(failure);
    } catch (_) {
      return const Left(UnexpectedFailure(
          message:
              'No pudimos leer el vendedor de este teléfono. Revisa Perfil → Vendedores antes de continuar.'));
    }
  }

  @override
  Future<void> discard(SelectedOfferSeller selection) async {
    final context = SellerOwner(selection.accountId, selection.storeId);
    final current = await repository.selected(context);
    final currentId = current.fold((failure) => throw failure, (id) => id);
    if (currentId == selection.sellerId) {
      final cleared = await repository.select(context, null);
      cleared.fold((failure) => throw failure, (_) {});
    }
  }
}
