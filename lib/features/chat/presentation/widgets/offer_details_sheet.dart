import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/photos/request_photo_gallery.dart';
import '../../../../shared/widgets/catalog_summary_card.dart';
import '../../domain/entities/chat_conversation.dart';

/// Secondary offer information lives outside the conversation layout.
class OfferDetailsSheet extends StatelessWidget {
  const OfferDetailsSheet(
      {super.key,
      required this.details,
      required this.itemTitle,
      this.sellerControl});
  final ChatConversation details;
  final String itemTitle;
  final Widget? sellerControl;

  static Future<void> show(BuildContext context,
          {required ChatConversation details,
          required String itemTitle,
          Widget? sellerControl}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) => OfferDetailsSheet(
            details: details,
            itemTitle: itemTitle,
            sellerControl: sellerControl),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .9),
            child: Material(
              color: AppColors.background,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                  top: false,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
                        child: Row(children: [
                          Expanded(
                              child: Text('Detalle de la oferta',
                                  style: AppTypography.h2)),
                          IconButton(
                              tooltip: 'Cerrar detalle',
                              constraints: const BoxConstraints(
                                  minWidth: 48, minHeight: 48),
                              onPressed: () => Navigator.pop(context),
                              icon: const AppLineIcon(AppIcons.close)),
                        ])),
                    Flexible(
                        fit: FlexFit.loose,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(itemTitle, style: AppTypography.title),
                                if (details.vehicleTitle?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 4),
                                  Text(details.vehicleTitle!,
                                      style: AppTypography.bodySm.copyWith(
                                          color: AppColors.textPrimary)),
                                ],
                                if (details.partType != null) ...[
                                  const SizedBox(height: 4),
                                  Text(catalogPartTypeLabel(details.partType!),
                                      style: AppTypography.meta.copyWith(
                                          color: AppColors.textPrimary)),
                                ],
                                const SizedBox(height: 20),
                                DecoratedBox(
                                    decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                            color: AppColors.border)),
                                    child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: _PriceDetails(details))),
                                if (sellerControl != null) ...[
                                  const SizedBox(height: 20),
                                  sellerControl!,
                                ],
                                if (details.offerPhotos.isNotEmpty) ...[
                                  const SizedBox(height: 24),
                                  RequestPhotoGallery(
                                      key: const Key('offer-photos-gallery'),
                                      urls: details.offerPhotos,
                                      title: 'FOTOS DE LA OFERTA'),
                                ],
                                if (details.requestDetails?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 24),
                                  Text('Solicitud del cliente',
                                      style: AppTypography.title),
                                  const SizedBox(height: 8),
                                  Text(details.requestDetails!,
                                      style: AppTypography.body),
                                ],
                                if (details.offerMessage?.trim().isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 24),
                                  Text('Nota de la tienda',
                                      style: AppTypography.title),
                                  const SizedBox(height: 8),
                                  Text(details.offerMessage!,
                                      style: AppTypography.body),
                                ],
                              ]),
                        )),
                  ])),
            ),
          ));
}

class _PriceDetails extends StatelessWidget {
  const _PriceDetails(this.details);
  final ChatConversation details;
  @override
  Widget build(BuildContext context) {
    if (details.price == null) {
      return Text('Precio a convenir', style: AppTypography.title);
    }
    final unit =
        details.unitPrice ?? (details.quantity == 1 ? details.price : null);
    final total = details.purchaseTotal;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              '${details.quantity} ${details.quantity == 1 ? 'unidad' : 'unidades'}${unit == null ? '' : ' × ${Formatters.currency(unit)}'}',
              style: AppTypography.body),
          const SizedBox(height: 12),
          _MoneyLine('Subtotal', Formatters.currency(details.price!)),
          const SizedBox(height: 8),
          _MoneyLine(
              'Delivery',
              details.deliveryCost == null
                  ? 'Retiro en tienda'
                  : details.deliveryCost == 0
                      ? 'Gratis'
                      : Formatters.currency(details.deliveryCost!)),
          const Divider(height: 24),
          if (total != null)
            _MoneyLine('Total', Formatters.currency(total), emphasized: true),
        ]);
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine(this.label, this.value, {this.emphasized = false});
  final String label;
  final String value;
  final bool emphasized;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final labelStyle =
            emphasized ? AppTypography.title : AppTypography.body;
        final valueStyle = emphasized ? AppTypography.h2 : AppTypography.body;
        if (constraints.maxWidth < 280 &&
            MediaQuery.textScalerOf(context).scale(1) > 1.25) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: 4),
                Text(value, textAlign: TextAlign.end, style: valueStyle),
              ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(label, style: labelStyle)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(value, textAlign: TextAlign.end, style: valueStyle)),
        ]);
      });
}
