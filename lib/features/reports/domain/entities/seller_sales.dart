import 'package:equatable/equatable.dart';

class SellerSales extends Equatable {
  const SellerSales(this.rows);
  final List<SellerSalesRow> rows;
  bool get hasSales => rows.any((row) => row.sales > 0);
  @override
  List<Object?> get props => [rows];
}

class SellerSalesRow extends Equatable {
  const SellerSalesRow(
      {required this.sellerId,
      required this.seller,
      required this.sales,
      required this.amount,
      required this.share});
  final String? sellerId;

  /// Server label preserves "Sin vendedor" and the removed-seller annotation.
  final String seller;
  final int sales;
  final double amount;
  final double share;
  @override
  List<Object?> get props => [sellerId, seller, sales, amount, share];
}
