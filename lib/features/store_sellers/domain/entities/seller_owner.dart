import 'package:equatable/equatable.dart';

class SellerOwner extends Equatable {
  const SellerOwner(this.accountId, this.storeId);
  final String accountId;
  final String storeId;
  @override
  List<Object?> get props => [accountId, storeId];
}
