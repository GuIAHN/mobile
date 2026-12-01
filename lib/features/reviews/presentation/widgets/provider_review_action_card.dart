import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/reviews_providers.dart';
import 'star_rating_input.dart';
import 'write_review_bottom_sheet.dart';

class ProviderReviewActionCard extends ConsumerWidget {
  final String targetId;
  final String providerProfileId;
  final String providerName;
  final String? offerId;
  final ReviewTargetProfile targetProfile;

  const ProviderReviewActionCard({
    super.key,
    required this.targetId,
    required this.providerProfileId,
    required this.providerName,
    this.offerId,
    this.targetProfile = ReviewTargetProfile.mechanic,
  });

  Future<void> _openForm(BuildContext context) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewBottomSheet(
        targetId: targetId,
        targetProfile:
            offerId == null ? targetProfile : ReviewTargetProfile.store,
        offerId: offerId,
        providerName: providerName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myReview = ref.watch(myReviewProvider((
      targetId: targetId,
      offerId: offerId,
      profile: offerId == null ? targetProfile : ReviewTargetProfile.store
    )));
    final hasPurchaseContext = offerId?.trim().isNotEmpty == true;

    if (myReview.isLoading) {
      return Container(
        height: 88,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    }

    if (myReview.hasError) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const AppLineIcon(
              AppIcons.cloudError,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'No pudimos cargar tu valoración.',
                style: AppTypography.bodySm,
              ),
            ),
            TextButton(
              onPressed: () {
                ref.invalidate(myReviewProvider((
                  targetId: targetId,
                  offerId: offerId,
                  profile: offerId == null
                      ? targetProfile
                      : ReviewTargetProfile.store
                )));
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.primaryInk,
              ),
              child: Text(
                'Reintentar',
                style: AppTypography.label.copyWith(
                  color: AppColors.primaryInk,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final status = myReview.valueOrNull;
    if (status == null) {
      return const SizedBox.shrink();
    }

    final review = status.review;
    return Semantics(
      container: true,
      label: review == null
          ? 'Puedes valorar tu experiencia con $providerName'
          : 'Tu valoración para $providerName es de ${review.rating} estrellas',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(
                  width: AppSpacing.xl3,
                  child: AppLineIcon(
                    AppIcons.rating,
                    size: AppIconSize.leading,
                    color: AppColors.warningInk,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review == null
                            ? 'Valora tu experiencia'
                            : 'Tu valoración',
                        style: AppTypography.title,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        review == null
                            ? (hasPurchaseContext
                                ? 'Ayuda a otros conductores a elegir mejor.'
                                : 'Valora el servicio que recibiste. Para publicar debes haber contactado desde Llamar o WhatsApp en la app.')
                            : 'Puedes actualizarla cuando quieras.',
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (review != null) ...[
              const SizedBox(height: AppSpacing.md),
              Center(
                key: const Key('provider-own-review-stars'),
                child: StarRatingInput(
                  rating: review.rating,
                  readOnly: true,
                  size: 24,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
                minHeight: AppSpacing.buttonHeightMd,
              ),
              child: OutlinedButton.icon(
                onPressed: () => _openForm(context),
                icon: AppLineIcon(
                  review == null ? AppIcons.reviews : AppIcons.edit,
                  size: AppIconSize.action,
                ),
                label: Text(
                  review == null ? 'DEJAR VALORACIÓN' : 'EDITAR VALORACIÓN',
                  style: AppTypography.label.copyWith(
                    color: AppColors.primaryInk,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.md,
                  ),
                  foregroundColor: AppColors.primaryInk,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
