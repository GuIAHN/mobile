import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/domain/entities/pending_review.dart';
import '../../../../core/utils/media_url.dart';
import '../providers/reviews_providers.dart';
import '../widgets/write_review_bottom_sheet.dart';

class PendingReviewsPage extends ConsumerWidget {
  const PendingReviewsPage({super.key});

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    PendingReview item,
  ) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WriteReviewBottomSheet(
        targetId: item.targetId,
        conversationId: item.conversationId,
        offerId: item.offerId,
        providerName: item.providerName,
      ),
    );
    if (!context.mounted) return;
    if (saved == true) {
      context.go(RouteNames.home);
    } else {
      // The queue can be older than the saved review, including when another
      // session completed it. Reconcile the list and badge on dismissal too.
      ref.invalidate(pendingReviewsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingReviewsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: AppColors.background,
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => context.pop(),
          icon: const AppLineIcon(AppIcons.back),
        ),
        title: Text('Reseñas pendientes', style: AppTypography.title),
      ),
      body: SafeArea(
        top: false,
        child: pending.when(
          loading: () => const _PendingLoading(),
          error: (error, _) => _PendingError(
            onRetry: () => ref.invalidate(pendingReviewsProvider),
          ),
          data: (items) => items.isEmpty
              ? const _PendingEmpty()
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.refresh(pendingReviewsProvider.future),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.lg,
                      AppSpacing.xl,
                      AppSpacing.xl3,
                    ),
                    children: [
                      Text('Tu experiencia cuenta', style: AppTypography.h1),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Comparte tu experiencia con estos proveedores. La puntuación es obligatoria y el comentario es opcional.',
                        style: AppTypography.bodySm,
                      ),
                      const SizedBox(height: AppSpacing.xl2),
                      for (final item in items) ...[
                        _PendingReviewCard(
                          key: ValueKey('pending-review-${item.id}'),
                          item: item,
                          onPressed: () => _review(context, ref, item),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _PendingReviewCard extends ConsumerStatefulWidget {
  final PendingReview item;
  final VoidCallback onPressed;

  const _PendingReviewCard(
      {super.key, required this.item, required this.onPressed});

  @override
  ConsumerState<_PendingReviewCard> createState() => _PendingReviewCardState();
}

class _PendingReviewCardState extends ConsumerState<_PendingReviewCard> {
  bool _dismissing = false;
  bool _dismissFailed = false;

  Future<void> _dismiss() async {
    if (_dismissing) return;
    setState(() {
      _dismissing = true;
      _dismissFailed = false;
    });
    final result = await ref
        .read(reviewsRepositoryProvider)
        .dismissPendingReview(widget.item.id);
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _dismissing = false;
        _dismissFailed = true;
      }),
      (_) => ref.invalidate(pendingReviewsProvider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final photoUrl = resolveMediaUrl(item.providerPhoto);
    return Semantics(
      container: true,
      label: 'Reseña pendiente para ${item.providerName}',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                ClipOval(
                  child: SizedBox.square(
                    dimension: 56,
                    child: photoUrl == null
                        ? const ColoredBox(
                            color: AppColors.primaryMuted,
                            child: AppLineIcon(
                              AppIcons.store,
                              color: AppColors.primaryInk,
                            ),
                          )
                        : Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const ColoredBox(
                              color: AppColors.primaryMuted,
                              child: AppLineIcon(
                                AppIcons.store,
                                color: AppColors.primaryInk,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.providerName,
                          style: AppTypography.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.eligibleAt == null
                            ? 'Experiencia pendiente'
                            : 'Disponible desde el ${MaterialLocalizations.of(context).formatShortDate(item.eligibleAt!.toLocal())}',
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _dismissing ? null : widget.onPressed,
                icon: const AppLineIcon(
                  AppIcons.rating,
                  size: AppIconSize.action,
                ),
                label: Text(
                  'DEJAR VALORACIÓN',
                  style: AppTypography.label.copyWith(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                ),
              ),
            ),
            if (item.id.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                key: ValueKey('dismiss-review-${item.id}'),
                onPressed: _dismissing ? null : _dismiss,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppColors.textSecondary,
                ),
                child: _dismissing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Descartar recordatorio'),
              ),
            ],
            if (_dismissFailed) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  'No pudimos descartar el recordatorio. Inténtalo de nuevo.',
                  style:
                      AppTypography.bodySm.copyWith(color: AppColors.errorInk),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PendingLoading extends StatelessWidget {
  const _PendingLoading();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.xl),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, __) => Container(
        height: 152,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _PendingError extends StatelessWidget {
  final VoidCallback onRetry;
  const _PendingError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLineIcon(
              AppIcons.cloudError,
              size: 56,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('No pudimos cargar tus reseñas', style: AppTypography.h2),
            const SizedBox(height: AppSpacing.sm),
            Text('Comprueba tu conexión e inténtalo nuevamente.',
                style: AppTypography.bodySm, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 48),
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
      ),
    );
  }
}

class _PendingEmpty extends ConsumerWidget {
  const _PendingEmpty();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: AppLineIcon(
                  AppIcons.selected,
                  size: 36,
                  color: AppColors.successInk,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Estás al día', style: AppTypography.h2),
            const SizedBox(height: AppSpacing.sm),
            Text('No tienes reseñas pendientes por ahora.',
                style: AppTypography.bodySm, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xl2),
            ElevatedButton(
              onPressed: () {
                context.go(RouteNames.home);
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(160, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'IR AL INICIO',
                style: AppTypography.label.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
