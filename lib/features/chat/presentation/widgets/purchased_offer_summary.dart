import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/chat_conversation.dart';
import 'offer_details_sheet.dart';

/// Compact purchase receipt pinned above the conversation.
class PurchasedOfferSummary extends StatelessWidget {
  const PurchasedOfferSummary({
    super.key,
    required this.details,
    required this.title,
    required this.photo,
    required this.isStore,
    this.sellerControl,
  });

  final ChatConversation details;
  final String title;
  final Widget photo;
  final bool isStore;
  final Widget? sellerControl;

  @override
  Widget build(BuildContext context) {
    final total = details.purchaseTotal;
    final vehicle = details.vehicleTitle?.trim();
    final rating = details.storeRating;
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: AppTypography.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        if (vehicle != null && vehicle.isNotEmpty)
          Text(vehicle,
              style: AppTypography.bodySm,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        if ((!isStore && rating != null) || details.hasDelivery)
          Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isStore && rating != null) ...[
                  const AppLineIcon(AppIcons.rating,
                      size: AppIconSize.inline, semanticLabel: 'Valoración'),
                  Text(
                      '${rating.toStringAsFixed(1)} (${details.storeReviewCount})',
                      style: AppTypography.meta),
                ],
                if (details.hasDelivery)
                  const AppLineIcon(AppIcons.delivery,
                      size: AppIconSize.inline,
                      semanticLabel: 'Servicio de entrega'),
              ]),
      ],
    );
    final amount = Text(
        total == null ? 'Total no disponible' : Formatters.currency(total),
        style: AppTypography.title,
        semanticsLabel:
            total == null ? null : 'Total ${Formatters.currency(total)}');
    return Row(children: [
      photo,
      const SizedBox(width: 10),
      Expanded(
          child: Tooltip(
              message: 'Ver detalle de la compra',
              child: InkWell(
                key: const Key('view-offer-details'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => OfferDetailsSheet.show(context,
                    details: details,
                    itemTitle: title,
                    sellerControl: sellerControl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(children: [
                    Expanded(
                        child: LayoutBuilder(builder: (context, constraints) {
                      if (MediaQuery.textScalerOf(context).scale(16) > 21 ||
                          constraints.maxWidth < 210) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [description, amount]);
                      }
                      return Row(children: [
                        Expanded(flex: 2, child: description),
                        const SizedBox(width: 8),
                        Flexible(
                            fit: FlexFit.tight,
                            child: Align(
                                alignment: Alignment.centerRight,
                                child: amount)),
                      ]);
                    })),
                    const SizedBox(width: 4),
                    const AppLineIcon(AppIcons.next,
                        size: AppIconSize.inline,
                        color: AppColors.textSecondary),
                  ]),
                ),
              ))),
    ]);
  }
}
