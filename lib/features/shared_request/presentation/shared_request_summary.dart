import 'package:flutter/material.dart';

import '../../../core/domain/enums/part_type.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../domain/shared_request.dart';

class SharedRequestSummary extends StatelessWidget {
  const SharedRequestSummary({required this.request, super.key});

  final SharedRequest request;

  @override
  Widget build(BuildContext context) {
    final category = request.category?.trim();
    final type = request.partType?.trim();
    final (ink, fill) = switch (request.status) {
      'OPEN' => (AppColors.successInk, AppColors.successLight),
      'EXPIRED' => (AppColors.warningInk, AppColors.warningLight),
      _ => (AppColors.grey700, AppColors.grey200),
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: fill, borderRadius: BorderRadius.circular(20)),
                child: Text(sharedStatusLabel(request.status),
                    style: AppTypography.label.copyWith(color: ink)),
              ),
              Text('Solo lectura',
                  style: AppTypography.meta.copyWith(color: AppColors.grey400)),
            ],
          ),
          const SizedBox(height: 20),
          Semantics(
              header: true,
              child: Text(request.title,
                  style: AppTypography.display
                      .copyWith(fontSize: 28, color: AppColors.surface))),
          if (request.vehicle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: AppLineIcon(AppIcons.vehicle,
                        size: AppIconSize.inline, color: AppColors.grey300)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(request.vehicle,
                        style: AppTypography.body
                            .copyWith(color: AppColors.grey300))),
              ],
            ),
          ],
          const SizedBox(height: 20),
          const Divider(color: AppColors.grey700, height: 1),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth;
            final twoColumns =
                width >= 2 * MediaQuery.textScalerOf(context).scale(112) + 16;
            final facts = [
              if (category != null && category.isNotEmpty)
                _Fact('Categoría', category),
              _Fact('Cantidad',
                  '${request.quantity} ${request.quantity == 1 ? "unidad" : "unidades"}'),
              if (type != null && type.isNotEmpty)
                _Fact('Tipo', partTypeLabelFromApi(type)),
              if (request.expiresAt != null)
                _Fact('Vencimiento',
                    Formatters.localDate(request.expiresAt!, withTime: true)),
            ];
            return Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                for (final fact in facts)
                  SizedBox(
                      width: twoColumns ? (width - 16) / 2 : width,
                      child: fact),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: AppTypography.meta.copyWith(color: AppColors.grey400)),
            const SizedBox(height: 2),
            Text(value,
                style: AppTypography.title.copyWith(color: AppColors.surface)),
          ],
        ),
      );
}
