import 'package:flutter/material.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/seller_sales.dart';
import 'seller_sales_presentation.dart';

/// Two lines at regular text sizes, naturally stacked with enlarged text.
class SellerSalesRowView extends StatelessWidget {
  const SellerSalesRowView(
      {super.key, required this.row, this.compact = false});
  final SellerSalesRow row;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = Text(SellerSalesPresentation.name(row),
        style: AppTypography.title,
        maxLines: compact && MediaQuery.textScalerOf(context).scale(15) <= 20
            ? 2
            : null,
        overflow: compact ? TextOverflow.ellipsis : null);
    final amount =
        Text(SellerSalesPresentation.amount(row), style: AppTypography.body);
    final activity = Text(SellerSalesPresentation.activity(row),
        style: AppTypography.bodySm);
    return Semantics(
      container: true,
      child: LayoutBuilder(builder: (context, constraints) {
        final stack = MediaQuery.textScalerOf(context).scale(15) > 20 ||
            constraints.maxWidth < 200;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stack) ...[
              name,
              const SizedBox(height: AppSpacing.xs),
              amount,
            ] else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: name),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                    child:
                        Align(alignment: Alignment.centerRight, child: amount)),
              ]),
            const SizedBox(height: AppSpacing.xs),
            activity,
          ],
        );
      }),
    );
  }
}
