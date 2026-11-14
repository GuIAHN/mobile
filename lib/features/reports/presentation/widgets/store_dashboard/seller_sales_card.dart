import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/store_dashboard.dart';
import '../../../domain/entities/seller_sales.dart';
import 'seller_sales_details_sheet.dart';
import 'seller_sales_presentation.dart';
import 'seller_sales_row.dart';

class SellerSalesCard extends StatelessWidget {
  const SellerSalesCard(
      {super.key,
      required this.metric,
      required this.onRetry,
      this.periodLabel});
  final MetricResult? metric;
  final VoidCallback onRetry;
  final String? periodLabel;
  @override
  Widget build(BuildContext context) {
    final sales = metric?.sellerSales;
    final preview = sales == null
        ? const <SellerSalesRow>[]
        : SellerSalesPresentation.preview(sales);
    return Container(
        key: const Key('seller-sales-card'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Entregadas · Sin envío · USD', style: AppTypography.bodySm),
          const SizedBox(height: 16),
          if (sales == null) ...[
            Text(
                metric == null || metric?.availability != 'AVAILABLE'
                    ? 'El desglose por vendedor no está disponible.'
                    : 'No pudimos mostrar el desglose por vendedor.',
                style: AppTypography.body),
            Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: AppColors.textPrimary,
                        textStyle: AppTypography.label),
                    child: const Text('Actualizar'))),
          ] else if (sales.rows.isEmpty)
            Text('No hay vendedores ni ventas para este período.',
                style: AppTypography.body)
          else ...[
            if (!sales.hasSales) ...[
              Text('Sin ventas entregadas en este período.',
                  style: AppTypography.bodySm),
              const SizedBox(height: 16),
            ],
            for (var index = 0; index < preview.length; index++) ...[
              if (index > 0)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1)),
              SellerSalesRowView(row: preview[index], compact: true),
            ],
            if (sales.rows.length > preview.length) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('seller-sales-open-details'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: AppColors.textPrimary,
                    textStyle: AppTypography.label,
                  ),
                  onPressed: () => SellerSalesDetailsSheet.show(context,
                      sales: sales, periodLabel: periodLabel),
                  child: Text('Ver desglose (${sales.rows.length})'),
                ),
              ),
            ],
          ],
        ]));
  }
}
