import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';

class SelectedOfferSeller {
  const SelectedOfferSeller(this.accountId, this.storeId, this.sellerId);
  final String accountId;
  final String storeId;
  final String sellerId;
}

/// Shared port: chat does not import the seller-management feature.
abstract class OfferSellerSelection {
  Future<Either<Failure, SelectedOfferSeller?>> forNewOffer();
  Future<void> discard(SelectedOfferSeller selection);
}
