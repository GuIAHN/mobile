import '../../domain/entities/seller_sales.dart';

abstract class SellerSalesModel {
  /// Missing/unsupported/malformed data stays unavailable; never invent zeros
  /// or silently show only a subset of a financial breakdown.
  static SellerSales? parse(Map<String, dynamic> metric) {
    if (metric['unit'] != 'currency_usd' ||
        metric['availability'] != 'AVAILABLE') {
      return null;
    }
    final payload = metric['payload'];
    if (payload is! Map ||
        payload['viz'] != 'status_table' ||
        payload['rows'] is! List) {
      return null;
    }
    final columns = payload['columns'];
    if (columns is List) {
      for (final column in columns) {
        if (column is Map &&
            column['key'] == 'amount' &&
            column['unit'] != 'currency_usd') {
          return null;
        }
      }
    }
    final rows = <SellerSalesRow>[];
    for (final item in payload['rows'] as List) {
      if (item is! Map) return null;
      double? number(dynamic value) => value is num
          ? value.toDouble()
          : value is String
              ? double.tryParse(value)
              : null;
      final sales = number(item['sales']);
      final amount = number(item['amount']);
      final share = number(item['share']);
      final name = item['seller'];
      if (name is! String ||
          name.trim().isEmpty ||
          item['sellerId'] != null && item['sellerId'] is! String ||
          sales == null ||
          !sales.isFinite ||
          sales < 0 ||
          sales != sales.truncateToDouble() ||
          amount == null ||
          !amount.isFinite ||
          amount < 0 ||
          share == null ||
          !share.isFinite ||
          share < 0 ||
          share > 100) {
        return null;
      }
      rows.add(SellerSalesRow(
          sellerId: item['sellerId'] as String?,
          seller: name,
          sales: sales.toInt(),
          amount: amount,
          share: share));
    }
    return SellerSales(List.unmodifiable(rows));
  }
}
