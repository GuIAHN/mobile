import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../domain/shared_request.dart';

class SharedQuoteCard extends StatelessWidget {
  const SharedQuoteCard({required this.quote, super.key});
  final SharedQuote quote;

  @override
  Widget build(BuildContext context) {
    final brand = quote.brand?.trim();
    final delivery = quote.delivery;
    final units =
        '${quote.quantity} ${quote.quantity == 1 ? "unidad" : "unidades"}';
    final unitPrice = quote.unitPrice;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const AppLineIcon(AppIcons.store, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                    header: true,
                    child: Text(quote.alias, style: AppTypography.h2)),
                if (brand != null && brand.isNotEmpty)
                  Text('Marca: $brand', style: AppTypography.bodySm),
              ],
            )),
          ]),
          const SizedBox(height: 20),
          _PriceLine(
              label: 'Repuestos', value: Formatters.currency(quote.subtotal)),
          const SizedBox(height: 2),
          Text(
              unitPrice == null
                  ? units
                  : '$units · ${Formatters.currency(unitPrice)} c/u',
              style: AppTypography.bodySm),
          const SizedBox(height: 12),
          _PriceLine(
            label: delivery == null ? 'Entrega' : 'Envío',
            value: delivery == null
                ? 'Retiro en tienda'
                : delivery == 0
                    ? 'Gratis'
                    : Formatters.currency(delivery),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          _PriceLine(
              label: 'Total',
              value: Formatters.currency(quote.total),
              isTotal: true),
          if (quote.historical || quote.changed) ...[
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppLineIcon(AppIcons.info,
                  size: AppIconSize.inline, color: AppColors.celesteInk),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                      [
                        if (quote.historical) 'Cotización histórica',
                        if (quote.changed)
                          'La solicitud cambió después de esta cotización.',
                      ].join('\n'),
                      style: AppTypography.bodySm)),
            ]),
          ],
        ],
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine(
      {required this.label, required this.value, this.isTotal = false});
  final String label, value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(label,
                style: isTotal ? AppTypography.title : AppTypography.body),
            if (isTotal)
              Text.rich(
                  TextSpan(text: value, children: [
                    TextSpan(text: ' USD', style: AppTypography.meta),
                  ]),
                  style:
                      AppTypography.display.copyWith(color: AppColors.primary))
            else
              Text(value, style: AppTypography.title),
          ],
        ),
      );
}
