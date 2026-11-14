import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/photos/request_photo_gallery.dart';
import '../../../../shared/photos/request_photo_image.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/media_url.dart';
import '../../../../shared/widgets/image_viewer_dialog.dart';
import '../../../../shared/widgets/catalog_summary_card.dart';
import '../../../../shared/utils/subcategory_presentation.dart';
import '../../domain/entities/chat_conversation.dart';
import '../../domain/entities/non_delivery_reason.dart';
import '_atoms/offer_price_breakdown.dart';
import 'store_contact_sheet.dart';
import 'offer_details_sheet.dart';

class ActiveOfferHeaderCard extends StatefulWidget {
  final ChatConversation details;
  final bool isStore;
  final VoidCallback? onBuyPressed;
  final VoidCallback? onDeliverPressed;
  final VoidCallback? onReviewPressed;
  final bool isCancelling;
  final bool isDelivering;
  final bool isBuying;
  final bool requiresPriceRefresh;
  final List<String> requestPhotoUrls;
  final bool requestPhotosLoading;
  final bool requestPhotosFailed;
  final VoidCallback? onRetryRequestPhotos;
  final Widget? updateNotice;
  final Widget? sellerControl;

  const ActiveOfferHeaderCard({
    super.key,
    required this.details,
    required this.isStore,
    this.onBuyPressed,
    this.onDeliverPressed,
    this.onReviewPressed,
    this.isCancelling = false,
    this.isDelivering = false,
    this.isBuying = false,
    this.requiresPriceRefresh = false,
    this.requestPhotoUrls = const [],
    this.requestPhotosLoading = false,
    this.requestPhotosFailed = false,
    this.onRetryRequestPhotos,
    this.updateNotice,
    this.sellerControl,
  });

  @override
  State<ActiveOfferHeaderCard> createState() => _ActiveOfferHeaderCardState();
}

class _ActiveOfferHeaderCardState extends State<ActiveOfferHeaderCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final isStore = widget.isStore;
    final showsRequestPhotos = isStore && widget.onRetryRequestPhotos != null;
    final itemTitle = presentSparePartTitle(
      spareBrand: details.spareBrand,
      categoryName: details.categoryName,
      subcategoryName: details.subcategoryName,
      isCatchAll: details.subcategoryIsCatchAll,
      audience: isStore
          ? SubcategoryPresentationAudience.store
          : SubcategoryPresentationAudience.requester,
      fallback: 'Repuesto solicitado',
    );
    final hasDetails = (details.requestDetails != null &&
            details.requestDetails!.isNotEmpty) ||
        (details.offerMessage != null && details.offerMessage!.isNotEmpty);

    final isBought = details.offerStatus == 'BOUGHT';
    final isDelivered = details.offerStatus == 'DELIVERED';
    final isCancelled = details.offerStatus == 'CANCELLED';
    final isDeclined = details.declinedAt != null;
    final statusLabel = isCancelled
        ? 'COMPRA CANCELADA'
        : isDelivered
            ? 'OFERTA ENTREGADA'
            : isBought
                ? 'COMPRA CONFIRMADA'
                : isDeclined
                    ? 'SOLICITUD DECLINADA'
                    : details.isInquiry
                        ? 'CONSULTA ABIERTA'
                        : 'OFERTA COTIZADA';
    final usesNeutralStatus = isDeclined || details.isInquiry;
    final usesStackedSummary = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.25;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding:
                EdgeInsets.fromLTRB(16, isStore ? 8 : 14, 16, isStore ? 4 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.updateNotice != null) widget.updateNotice!,
                // Imagen, datos y precio comparten una sola línea en teléfonos
                // regulares. En pantallas estrechas o con texto ampliado, el
                // precio baja para conservar la legibilidad.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OfferPhoto(
                      imageUrl: showsRequestPhotos
                          ? widget.requestPhotoUrls.firstOrNull
                          : details.offerPhotos.firstOrNull,
                      title: itemTitle,
                      photoCount: showsRequestPhotos
                          ? widget.requestPhotoUrls.length
                          : details.offerPhotos.length,
                      semanticLabel: showsRequestPhotos
                          ? 'Ver fotos de la solicitud'
                          : null,
                      onPressed: showsRequestPhotos &&
                              widget.requestPhotoUrls.isNotEmpty
                          ? () => RequestPhotoGallery.showViewer(context,
                              urls: widget.requestPhotoUrls)
                          : details.offerPhotos.isNotEmpty
                              ? () => RequestPhotoGallery.showViewer(context,
                                  urls: details.offerPhotos)
                              : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isCancelled
                                        ? AppColors.errorLight
                                        : usesNeutralStatus
                                            ? AppColors.grey100
                                            : AppColors.primaryMuted,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.hankenGrotesk(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      color: isCancelled
                                          ? AppColors.errorInk
                                          : usesNeutralStatus
                                              ? AppColors.grey700
                                              : AppColors.primary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                              if (details.hasDelivery) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.local_shipping_rounded,
                                  size: 13,
                                  color: AppColors.success,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            itemTitle,
                            style: GoogleFonts.hankenGrotesk(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (details.vehicleTitle != null) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.directions_car_rounded,
                                    size: 12, color: AppColors.textSecondary),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    details.vehicleTitle!,
                                    style: GoogleFonts.hankenGrotesk(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (!isStore && details.storeRating != null) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFF59E0B),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${details.storeRating!.toStringAsFixed(1)} (${details.storeReviewCount})',
                                  style: GoogleFonts.hankenGrotesk(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isStore && !usesStackedSummary) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width * .36),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Total', style: AppTypography.meta),
                                Text(
                                    details.hasFormalQuote
                                        ? (details.purchaseTotal == null
                                            ? 'Total no disponible'
                                            : Formatters.currency(
                                                details.purchaseTotal!))
                                        : 'A convenir',
                                    style: AppTypography.h2,
                                    textAlign: TextAlign.end),
                                if (details.hasFormalQuote)
                                  Text(
                                      '${details.quantity} ${details.quantity == 1 ? 'unidad' : 'unidades'}',
                                      style: AppTypography.meta),
                              ])),
                    ] else if (!usesStackedSummary) ...[
                      const SizedBox(width: 10),
                      _OfferPriceSummary(
                        details: details,
                        alignment: CrossAxisAlignment.end,
                      ),
                    ],
                  ],
                ),
                if (usesStackedSummary) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: isStore
                        ? Text(
                            details.hasFormalQuote &&
                                    details.purchaseTotal != null
                                ? 'Total ${Formatters.currency(details.purchaseTotal!)}'
                                : 'A convenir',
                            style: AppTypography.h2,
                            textAlign: TextAlign.end)
                        : _OfferPriceSummary(
                            details: details,
                            alignment: CrossAxisAlignment.end),
                  ),
                ],

                if (isStore &&
                    widget.onRetryRequestPhotos != null &&
                    (widget.requestPhotosLoading ||
                        widget.requestPhotosFailed ||
                        widget.requestPhotoUrls.isEmpty)) ...[
                  const SizedBox(height: 8),
                  if (widget.requestPhotosLoading)
                    Semantics(
                        liveRegion: true,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text('Cargando fotos de la solicitud…',
                                style: AppTypography.bodySm))),
                  if (widget.requestPhotosFailed) ...[
                    Semantics(
                        liveRegion: true,
                        child: Text(
                            'No pudimos cargar las fotos de la solicitud.',
                            style: AppTypography.bodySm
                                .copyWith(color: AppColors.errorInk))),
                    OutlinedButton(
                        onPressed: widget.onRetryRequestPhotos,
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: AppColors.textPrimary,
                            textStyle: AppTypography.label),
                        child: const Text('Reintentar fotos')),
                  ] else if (!widget.requestPhotosLoading &&
                      widget.requestPhotoUrls.isEmpty)
                    Text('Esta solicitud no tiene fotos adjuntas.',
                        style: AppTypography.bodySm),
                ],

                if (isStore)
                  TextButton(
                      key: const Key('view-offer-details'),
                      onPressed: () => OfferDetailsSheet.show(context,
                          details: details,
                          itemTitle: itemTitle,
                          sellerControl: widget.sellerControl),
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          textStyle: AppTypography.label,
                          minimumSize: const Size(double.infinity, 48),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          alignment: Alignment.centerLeft),
                      child: const Text('Ver detalle')),
                if (!isStore && hasDetails) ...[
                  Semantics(
                    expanded: _isExpanded,
                    child: TextButton(
                      key: const Key('toggle-offer-details'),
                      onPressed: () =>
                          setState(() => _isExpanded = !_isExpanded),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        textStyle: AppTypography.label,
                        minimumSize: const Size(double.infinity, 48),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(children: [
                        RotatedBox(
                            quarterTurns: _isExpanded ? 2 : 0,
                            child: const AppLineIcon(AppIcons.expand,
                                size: AppIconSize.action)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(isStore
                                ? (details.offerPhotos.isEmpty
                                    ? 'Detalles'
                                    : 'Detalles y fotos (${details.offerPhotos.length})')
                                : (_isExpanded
                                    ? 'Ocultar detalles de la solicitud'
                                    : 'Ver detalles y notas de la solicitud'))),
                      ]),
                    ),
                  ),
                  if (_isExpanded) ...[
                    if (hasDetails) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.grey50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (details.requestDetails != null &&
                                details.requestDetails!.isNotEmpty) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2, right: 6),
                                    child: Icon(Icons.notes_rounded,
                                        size: 13,
                                        color: AppColors.textSecondary),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Solicitud cliente: "${details.requestDetails}"',
                                      style: AppTypography.bodySm,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (details.offerMessage != null &&
                                details.offerMessage!.isNotEmpty) ...[
                              if (details.requestDetails != null &&
                                  details.requestDetails!.isNotEmpty)
                                const Divider(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2, right: 6),
                                    child: Icon(Icons.storefront_outlined,
                                        size: 13, color: AppColors.primary),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Nota tienda: "${details.offerMessage}"',
                                      style: GoogleFonts.hankenGrotesk(
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],

                // ── Botones / Banners de Acción Contextuales ──────────────
                if (details.offerId != null) ...[
                  if (!isStore ||
                      isBought ||
                      isDelivered ||
                      isCancelled ||
                      isDeclined)
                    const SizedBox(height: 12),

                  // 1. Consumidor: Comprar Ahora (solo si ya hay precio)
                  if (!isStore &&
                      !details.isInquiry &&
                      (!isBought && !isDelivered && !isCancelled))
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('buy-offer-button'),
                        onPressed: widget.isBuying ||
                                (!widget.requiresPriceRefresh &&
                                    details.purchaseTotal == null)
                            ? null
                            : widget.onBuyPressed,
                        icon: widget.isBuying
                            ? SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                    value:
                                        MediaQuery.disableAnimationsOf(context)
                                            ? 0.5
                                            : null,
                                    strokeWidth: 2,
                                    color: AppColors.textOnPrimary,
                                    semanticsLabel: 'Procesando compra'))
                            : const AppLineIcon(AppIcons.purchases,
                                size: 18, color: AppColors.textOnPrimary),
                        label: Text(
                          widget.isBuying
                              ? 'Procesando…'
                              : widget.requiresPriceRefresh
                                  ? 'Actualizar oferta'
                                  : details.purchaseTotal != null
                                      ? 'Comprar Ahora • ${Formatters.currency(details.purchaseTotal!)}'
                                      : 'Total no disponible',
                          style: GoogleFonts.hankenGrotesk(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32),
                          ),
                        ),
                      ),
                    )

                  // 2. Consumidor: Esperando entrega + Acciones Directas de Contacto
                  else if (!isStore && isBought)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color:
                                AppColors.successLight.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color:
                                    AppColors.success.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_outline_rounded,
                                  size: 16, color: AppColors.successInk),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Compra en proceso • Contacta a la tienda',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.hankenGrotesk(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.successInk,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () => StoreContactSheet.show(
                              context,
                              details: details,
                              isPostPurchase: false,
                            ),
                            icon: const AppLineIcon(
                              AppIcons.store,
                              size: AppIconSize.inline,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              'Ver datos de la tienda',
                              style: GoogleFonts.hankenGrotesk(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(
                                color: AppColors.primary,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(32),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )

                  // 3. Tienda: Marcar como Entregado
                  else if (isStore && isBought)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        key: const Key('deliver-offer-button'),
                        onPressed: widget.isDelivering || widget.isCancelling
                            ? null
                            : widget.onDeliverPressed,
                        icon: widget.isDelivering
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                        label: Text(
                          widget.isDelivering
                              ? 'Marcando entrega…'
                              : 'Marcar como Entregado',
                          style: GoogleFonts.hankenGrotesk(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          disabledBackgroundColor: AppColors.success,
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32),
                          ),
                        ),
                      ),
                    )

                  // 4. Entregado -> Reseñas / Calificar
                  else if (isDelivered)
                    _buildReviewSection(context, details, isStore)
                  else if (isCancelled)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppLineIcon(
                            AppIcons.cancellation,
                            color: AppColors.errorInk,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  switch (details.cancelSource) {
                                    'SYSTEM' =>
                                      'Compra cancelada automáticamente',
                                    'STORE' => 'Compra cancelada por la tienda',
                                    'CONSUMER' =>
                                      'Compra cancelada por el comprador',
                                    _ => 'Compra cancelada',
                                  },
                                  style: GoogleFonts.hankenGrotesk(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.errorInk,
                                  ),
                                ),
                                if (details.cancelReasonCode != null &&
                                    details.cancelReasonCode!.trim().isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      nonDeliveryReasonLabel(
                                        details.cancelReasonCode!,
                                      ),
                                      style: GoogleFonts.hankenGrotesk(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.35,
                                        color: AppColors.errorInk,
                                      ),
                                    ),
                                  ),
                                if (details.cancelReason != null &&
                                    details.cancelReason!
                                        .trim()
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    details.cancelReason!,
                                    style: GoogleFonts.hankenGrotesk(
                                      fontSize: 12.5,
                                      height: 1.35,
                                      color: AppColors.errorInk,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewSection(
      BuildContext context, ChatConversation details, bool isStore) {
    if (details.hasReviewed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      isStore ? 'RESEÑA RECIBIDA' : 'TU RESEÑA ENVIADA',
                      style: GoogleFonts.hankenGrotesk(
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < (details.reviewRating ?? 5)
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
            if (details.reviewComment != null &&
                details.reviewComment!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '"${details.reviewComment}"',
                style: GoogleFonts.hankenGrotesk(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (!isStore) {
      return SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton.icon(
          onPressed: widget.onReviewPressed,
          icon: const Icon(Icons.star_outline_rounded,
              size: 18, color: Colors.amber),
          label: Text(
            'Calificar Experiencia con la Tienda',
            style: GoogleFonts.hankenGrotesk(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.amber.shade900,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.amber.shade700),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(32),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _OfferPhoto extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final int photoCount;

  const _OfferPhoto({
    required this.imageUrl,
    required this.title,
    this.onPressed,
    this.semanticLabel,
    this.photoCount = 1,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedImageUrl = resolveMediaUrl(imageUrl);
    final hasImage = resolvedImageUrl != null;
    final content = SizedBox.square(
      dimension: 58,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.grey100,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: hasImage
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    RequestPhotoImage(url: resolvedImageUrl, fit: BoxFit.cover),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.textPrimary.withValues(alpha: 0.76),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: photoCount > 1
                                ? Text('$photoCount',
                                    style: AppTypography.bodySm
                                        .copyWith(color: Colors.white))
                                : const AppLineIcon(AppIcons.externalLink,
                                    size: AppIconSize.inline,
                                    color: Colors.white)),
                      ),
                    ),
                  ],
                )
              : const Center(
                  child: AppLineIcon(
                    AppIcons.offer,
                    size: AppIconSize.leading,
                    color: AppColors.primary,
                  ),
                ),
        ),
      ),
    );

    if (!hasImage) return content;

    return Semantics(
      button: true,
      label: semanticLabel ?? 'Ampliar imagen de la oferta',
      hint:
          'Abre ${photoCount > 1 ? '$photoCount fotos' : 'la imagen'} a pantalla completa con zoom',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed ??
              () => ImageViewerDialog.show(
                    context,
                    resolvedImageUrl,
                    title: title,
                  ),
          child: ExcludeSemantics(child: content),
        ),
      ),
    );
  }
}

class _OfferPriceSummary extends StatelessWidget {
  final ChatConversation details;
  final CrossAxisAlignment alignment;

  const _OfferPriceSummary({
    required this.details,
    required this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        OfferPriceBreakdown(
          productCost: details.price,
          quantity: details.quantity,
          unitPrice: details.unitPrice ??
              (details.quantity == 1 ? details.price : null),
          deliveryCost: details.deliveryCost,
          totalCost: details.totalCost,
        ),
        if (details.partType != null) ...[
          const SizedBox(height: 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                catalogPartTypeLabel(details.partType!),
                style: GoogleFonts.hankenGrotesk(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
