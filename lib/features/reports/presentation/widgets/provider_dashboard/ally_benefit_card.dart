import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_icons.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/ally_benefits.dart';
import '../../providers/ally_benefits_provider.dart';

const _months = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre'
];

String _usd(String decimal) => 'USD ${decimal.replaceFirst('.', ',')}';

class AllyBenefitCard extends ConsumerWidget {
  const AllyBenefitCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(allyBenefitsProvider);
    return current.when(
        skipLoadingOnRefresh: false,
        loading: () => const LinearProgressIndicator(
            semanticsLabel: 'Consultando devolución del mes'),
        error: (_, __) => TextButton.icon(
            style: TextButton.styleFrom(
                foregroundColor: AppColors.celesteInk,
                minimumSize: const Size(48, 48)),
            onPressed: () => ref.invalidate(allyBenefitsProvider),
            icon: const Icon(AppIcons.retry),
            label: const Text('Reintentar consulta de Aliados GUIA')),
        data: (month) {
          final benefit = month.benefit;
          if (benefit == null) return const SizedBox.shrink();
          final monthName = _months[int.parse(month.period.substring(5)) - 1];
          return _MonthlyBenefit(
              period: '$monthName de ${month.period.substring(0, 4)}',
              benefit: benefit);
        });
  }
}

class _MonthlyBenefit extends StatelessWidget {
  final String period;
  final AllyBenefit benefit;
  const _MonthlyBenefit({required this.period, required this.benefit});

  @override
  Widget build(BuildContext context) {
    return Semantics(
        container: true,
        child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.lg),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                border: Border.all(color: AppColors.grey300)),
            clipBehavior: Clip.antiAlias,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColoredBox(
                      color: AppColors.primaryMuted,
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md),
                          child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.xs,
                              children: [
                                Text.rich(
                                    const TextSpan(children: [
                                      WidgetSpan(
                                          alignment:
                                              PlaceholderAlignment.middle,
                                          child: Icon(AppIcons.ally,
                                              size: 20,
                                              color: AppColors.warningInk)),
                                      TextSpan(text: '  Aliados GUIA')
                                    ]),
                                    style: AppTypography.title),
                                Text(period,
                                    style: AppTypography.bodySm
                                        .copyWith(color: AppColors.grey800)),
                              ]))),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xl,
                          AppSpacing.lg, AppSpacing.xl, AppSpacing.lg),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Devolución acumulada',
                                style: AppTypography.bodySm),
                            const SizedBox(height: AppSpacing.xs),
                            Text(_usd(benefit.rewardUsd),
                                style: AppTypography.display
                                    .copyWith(fontSize: 36, letterSpacing: -1)),
                            const SizedBox(height: AppSpacing.sm),
                            Text('3 % de ${_usd(benefit.baseUsd)} en repuestos',
                                style: AppTypography.body),
                            const Divider(height: 24),
                            Text(
                                '${benefit.purchases} ${benefit.purchases == 1 ? 'compra entregada' : 'compras entregadas'}',
                                style: AppTypography.bodySm),
                          ])),
                ])));
  }
}
