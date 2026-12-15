import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_icons.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/ally_benefits.dart';
import '../../providers/ally_benefits_provider.dart';
import 'ally_invitation_card.dart';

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
  const AllyBenefitCard({super.key, this.invitationOnly = false});
  final bool invitationOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(allyBenefitsProvider);
    if (invitationOnly && current.asData?.value.invitation == null) {
      return const SizedBox.shrink();
    }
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
          final invitation = month.invitation;
          if (invitation != null) {
            return AllyInvitationCard(invitation: invitation);
          }
          final benefit = month.benefit;
          if (benefit == null) return const SizedBox.shrink();
          final monthName = _months[int.parse(month.period.substring(5)) - 1];
          return _MonthlyBenefit(
              period: '$monthName de ${month.period.substring(0, 4)}',
              refreshAfter: month.refreshAfter,
              benefit: benefit);
        });
  }
}

class _MonthlyBenefit extends StatelessWidget {
  final String period;
  final Duration refreshAfter;
  final AllyBenefit benefit;
  const _MonthlyBenefit(
      {required this.period,
      required this.refreshAfter,
      required this.benefit});

  static const Color _amberLight = Color(0xFFFFF7E0);
  static const Color _amberWarm = Color(0xFFFFE4A3);
  static const Color _amberBorder = Color(0xFFD97706);
  static const Color _amberSoftBorder = Color(0xFFF3D082);

  @override
  Widget build(BuildContext context) {
    final daysLeft = refreshAfter.isNegative ? 0 : refreshAfter.inDays;
    final closingLabel =
        daysLeft <= 1 ? 'Último día del mes' : 'Cierra en $daysLeft días';
    final motivationCopy = benefit.purchases == 0
        ? 'Cada compra entregada suma un 3 % directo a tu devolución mensual.'
        : 'Sigue comprando en GuIA para aumentar tu devolución del mes.';

    return Semantics(
        container: true,
        child: Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.lg),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                border: Border.all(color: _amberSoftBorder),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x14D97706),
                      blurRadius: 12,
                      offset: Offset(0, 4))
                ]),
            clipBehavior: Clip.antiAlias,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_amberLight, _amberWarm]),
                          border: Border(
                              bottom: BorderSide(color: _amberSoftBorder))),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(AppIcons.ally,
                                                size: AppIconSize.action,
                                                color: AppColors.warningInk),
                                            const SizedBox(
                                                width: AppSpacing.sm),
                                            Flexible(
                                                child: Text('Aliados GUIA',
                                                    style: AppTypography.title
                                                        .copyWith(
                                                            color: AppColors
                                                                .warningInk)))
                                          ]),
                                      DecoratedBox(
                                          decoration: BoxDecoration(
                                              color: AppColors.warningInk,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppSpacing.radiusFull),
                                              border: Border.all(
                                                  color: _amberBorder)),
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: AppSpacing.md,
                                                      vertical: AppSpacing.xs),
                                              child: Text('3 % Cashback',
                                                  style: AppTypography.meta
                                                      .copyWith(
                                                          color: AppColors
                                                              .textOnPrimary,
                                                          fontWeight: FontWeight
                                                              .w700))))
                                    ]),
                                const SizedBox(height: AppSpacing.xs),
                                Text(period,
                                    style: AppTypography.bodySm
                                        .copyWith(color: AppColors.warningInk)),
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
                            const Divider(height: AppSpacing.xl2),
                            Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  Text(
                                      '${benefit.purchases} ${benefit.purchases == 1 ? 'compra entregada' : 'compras entregadas'}',
                                      style: AppTypography.bodySm.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600)),
                                  DecoratedBox(
                                      decoration: BoxDecoration(
                                          color: _amberLight,
                                          borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusFull),
                                          border: Border.all(
                                              color: _amberSoftBorder)),
                                      child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: AppSpacing.xs),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(AppIcons.time,
                                                    size: 14,
                                                    color:
                                                        AppColors.warningInk),
                                                const SizedBox(
                                                    width: AppSpacing.xs),
                                                Flexible(
                                                    child: Text(closingLabel,
                                                        style: AppTypography
                                                            .meta
                                                            .copyWith(
                                                                color: AppColors
                                                                    .warningInk)))
                                              ])))
                                ]),
                            const SizedBox(height: AppSpacing.sm),
                            Text(motivationCopy, style: AppTypography.bodySm),
                          ])),
                ])));
  }
}
