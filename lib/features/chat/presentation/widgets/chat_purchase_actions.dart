import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Secondary purchase actions share the existing chat toolbar.
class ChatPurchaseActions extends StatelessWidget {
  const ChatPurchaseActions({
    super.key,
    required this.isStore,
    required this.onCancel,
    this.isCancelling = false,
    this.isDelivering = false,
  });

  final bool isStore;
  final VoidCallback onCancel;
  final bool isCancelling;
  final bool isDelivering;

  @override
  Widget build(BuildContext context) {
    if (isCancelling) {
      return const IconButton(
        tooltip: 'Cancelando compra',
        onPressed: null,
        constraints: BoxConstraints(minWidth: 48, minHeight: 48),
        icon: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return PopupMenuButton<String>(
      key: const Key('chat-purchase-menu'),
      tooltip: 'Opciones de compra',
      enabled: !isDelivering,
      constraints: const BoxConstraints(minWidth: 208, maxWidth: 264),
      position: PopupMenuPosition.under,
      offset: const Offset(0, AppSpacing.xs),
      menuPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      elevation: 3,
      shadowColor: AppColors.textPrimary.withValues(alpha: .12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: const BorderSide(color: AppColors.border, width: .5),
      ),
      clipBehavior: Clip.antiAlias,
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      icon: const AppLineIcon(AppIcons.more,
          size: AppIconSize.action, color: AppColors.textPrimary),
      onSelected: (_) => onCancel(),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'cancel',
          height: 48,
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
          child: Row(children: [
            const ExcludeSemantics(
              child: AppLineIcon(AppIcons.cancellation,
                  size: AppIconSize.action, color: AppColors.errorInk),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Text(isStore ? 'No lo entregaré' : 'Cancelar compra',
                  style: AppTypography.body.copyWith(
                      color: AppColors.errorInk, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ],
    );
  }
}
