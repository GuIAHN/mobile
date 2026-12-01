import 'package:intl/intl.dart';
import '../../../domain/entities/seller_sales.dart';

/// Display aliases and bounded previews; amounts and shares stay server-owned.
abstract final class SellerSalesPresentation {
  static final _currency =
      NumberFormat.currency(locale: 'es', symbol: 'USD ', decimalDigits: 2);
  static final _percent = NumberFormat('0.#', 'es');

  static String name(SellerSalesRow row) =>
      row.sellerId == null ? 'Tienda' : row.seller;
  static String amount(SellerSalesRow row) => _currency.format(row.amount);
  static String activity(SellerSalesRow row) =>
      '${row.sales} ${row.sales == 1 ? 'venta' : 'ventas'} · ${_percent.format(row.share)} %';

  /// Always keeps the store visible while preserving named sellers' API order.
  static List<SellerSalesRow> preview(SellerSales sales) {
    if (sales.rows.length <= 3) return sales.rows;
    final store = sales.rows.where((row) => row.sellerId == null).firstOrNull;
    return [
      ...sales.rows
          .where((row) => row.sellerId != null)
          .take(store == null ? 3 : 2),
      if (store != null) store,
    ];
  }
}
