import '../../../../core/utils/quote_amounts.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/domain/enums/offer_status.dart';
import '../../../../core/domain/entities/sale_case.dart';

class ChatConversation extends Equatable {
  final String id;

  /// Identificador del chat en tiempo real.
  ///
  /// En la bandeja general coincide con [id]. En el detalle de una solicitud,
  /// [id] identifica la oferta y este campo permite asociar `message.new` con
  /// el card correcto sin volver a consultar toda la pantalla.
  final String? conversationId;
  final String threadId;
  final String participantName;
  final String? participantAvatarUrl;
  final String lastMessage;

  /// Autoría del último mensaje cuando el API o el canal en tiempo real la
  /// conocen. `null` conserva compatibilidad con respuestas antiguas.
  final bool? lastMessageIsFromMe;
  final int unreadCount;

  /// Null until the conversation has a visible message.
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  final String? offerId;
  final String? offerStatus;
  final String? searchMatchId;
  final DateTime? declinedAt;
  final String? declineReason;
  final DateTime? cancelledAt;
  final String? cancelSource;
  final String? cancelReason;
  final String? cancelReasonCode;
  final String? deliverySource;
  final DateTime? storeMarkedDeliveredAt;
  final DateTime? consolidationDeadlineAt;
  final SaleCase? activeCase;

  // Pricing Quote Fields
  final bool hasQuote;
  final bool isInquiry;
  final double? price;
  final int quantity;
  final double? unitPrice;
  final bool quantityAssumed;
  final double? deliveryCost;
  final double? totalCost;
  final String? spareBrand;
  final String? sparePhotoUrl;
  final List<String> sparePhotoUrls;
  final bool requestChangedSinceQuote;

  // Store trust & contact signals (offer card, estilo marketplace)
  final String? storeLogoUrl;
  final String? storeUserId;
  final String? storeId;
  final String? storePhone;
  final String? storeAddress;
  final double? storeLat;
  final double? storeLng;
  final bool verified;
  final bool hasDelivery;
  final double? distanceKm;
  final double? storeRating;
  final int storeReviewCount;
  final String? note;
  final bool hasConversation;
  final bool hasReviewed;
  final int? reviewRating;
  final String? reviewComment;

  // Contextual Request & Offer Details
  final String? vehicleTitle;
  final String? subcategoryName;
  final bool subcategoryIsCatchAll;
  final String? categoryId;
  final String? categoryName;
  final String? partType;
  final String? requestDetails;
  final String? offerMessage;

  const ChatConversation({
    required this.id,
    this.conversationId,
    required this.threadId,
    required this.participantName,
    this.participantAvatarUrl,
    required this.lastMessage,
    this.lastMessageIsFromMe,
    required this.unreadCount,
    required this.lastMessageAt,
    this.createdAt,
    this.offerId,
    this.offerStatus,
    this.searchMatchId,
    this.declinedAt,
    this.declineReason,
    this.cancelledAt,
    this.cancelSource,
    this.cancelReason,
    this.cancelReasonCode,
    this.deliverySource,
    this.storeMarkedDeliveredAt,
    this.consolidationDeadlineAt,
    this.activeCase,
    this.hasQuote = false,
    this.isInquiry = false,
    this.price,
    this.quantity = 1,
    this.unitPrice,
    this.quantityAssumed = false,
    this.deliveryCost,
    this.totalCost,
    this.spareBrand,
    this.sparePhotoUrl,
    this.sparePhotoUrls = const [],
    this.requestChangedSinceQuote = false,
    this.storeLogoUrl,
    this.storeUserId,
    this.storeId,
    this.storePhone,
    this.storeAddress,
    this.storeLat,
    this.storeLng,
    this.verified = false,
    this.hasDelivery = false,
    this.distanceKm,
    this.storeRating,
    this.storeReviewCount = 0,
    this.note,
    this.hasConversation = false,
    this.hasReviewed = false,
    this.reviewRating,
    this.reviewComment,
    this.vehicleTitle,
    this.subcategoryName,
    this.subcategoryIsCatchAll = false,
    this.categoryId,
    this.categoryName,
    this.partType,
    this.requestDetails,
    this.offerMessage,
  });

  List<String> get offerPhotos => sparePhotoUrls.isNotEmpty
      ? sparePhotoUrls
      : [
          if (sparePhotoUrl != null && sparePhotoUrl!.isNotEmpty) sparePhotoUrl!
        ];

  String get formattedPrice {
    if (!hasQuote || price == null) return 'Sin cotizar';
    return '\$${price!.toStringAsFixed(price! % 1 == 0 ? 0 : 2)}';
  }

  /// The same amount is displayed, confirmed and sent as expectedTotal.
  double? get purchaseTotal {
    if (totalCost == null &&
        (price == null ||
            !price!.isFinite ||
            (deliveryCost != null && !deliveryCost!.isFinite))) {
      return null;
    }
    final total = totalCost ?? QuoteAmounts.total(price, deliveryCost);
    return total != null && total.isFinite && total >= 0 ? total : null;
  }

  String get formattedTotalCost {
    final total = purchaseTotal;
    if (total == null) return formattedPrice;
    return '\$${total.toStringAsFixed(total % 1 == 0 ? 0 : 2)}';
  }

  /// Distancia legible para chips ("1.2 km"). Null si no hay dato válido.
  String? get formattedDistance {
    final d = distanceKm;
    if (d == null || d <= 0) return null;
    return '${d.toStringAsFixed(1)} km';
  }

  String get realtimeConversationId => conversationId ?? id;

  /// Quotes without messages keep their publication date for sorting.
  DateTime? get activityAt => lastMessageAt ?? createdAt;

  static int compareRecent(ChatConversation a, ChatConversation b) {
    final aDate = a.activityAt;
    final bDate = b.activityAt;
    final byDate = aDate == null
        ? (bDate == null ? 0 : 1)
        : (bDate == null ? -1 : bDate.compareTo(aDate));
    return byDate != 0 ? byDate : b.id.compareTo(a.id);
  }

  /// Una consulta sin precio abre un chat, pero todavía no es una cotización.
  bool get hasFormalQuote => !isInquiry && price != null;

  /// La identidad real de la tienda solo se revela después de registrar una
  /// compra. CANCELLED conserva la identidad porque ese estado ocurre después
  /// de BOUGHT y volver a ocultarla rompería el historial de la conversación.
  bool get revealsStoreIdentity =>
      OfferStatusX.fromApi(offerStatus).revealsIdentity;

  /// Una conversación deja de ser accionable en la bandeja cuando la compra
  /// ya fue entregada y el consumidor completó su reseña.
  bool get isCompletedAfterReview =>
      offerStatus?.toUpperCase() == 'DELIVERED' && hasReviewed;

  ChatConversation withRealtimePreview({
    required String lastMessage,
    required bool lastMessageIsFromMe,
    required int unreadCount,
    required DateTime? lastMessageAt,
  }) {
    return ChatConversation(
      id: id,
      conversationId: conversationId,
      threadId: threadId,
      participantName: participantName,
      participantAvatarUrl: participantAvatarUrl,
      lastMessage: lastMessage,
      lastMessageIsFromMe: lastMessageIsFromMe,
      unreadCount: unreadCount,
      lastMessageAt: lastMessageAt,
      createdAt: createdAt,
      offerId: offerId,
      offerStatus: offerStatus,
      searchMatchId: searchMatchId,
      declinedAt: declinedAt,
      declineReason: declineReason,
      cancelledAt: cancelledAt,
      cancelSource: cancelSource,
      cancelReason: cancelReason,
      cancelReasonCode: cancelReasonCode,
      deliverySource: deliverySource,
      storeMarkedDeliveredAt: storeMarkedDeliveredAt,
      consolidationDeadlineAt: consolidationDeadlineAt,
      activeCase: activeCase,
      hasQuote: hasQuote,
      isInquiry: isInquiry,
      price: price,
      quantity: quantity,
      unitPrice: unitPrice,
      quantityAssumed: quantityAssumed,
      deliveryCost: deliveryCost,
      totalCost: totalCost,
      spareBrand: spareBrand,
      sparePhotoUrl: sparePhotoUrl,
      sparePhotoUrls: sparePhotoUrls,
      requestChangedSinceQuote: requestChangedSinceQuote,
      storeLogoUrl: storeLogoUrl,
      storeUserId: storeUserId,
      storeId: storeId,
      storePhone: storePhone,
      storeAddress: storeAddress,
      storeLat: storeLat,
      storeLng: storeLng,
      verified: verified,
      hasDelivery: hasDelivery,
      distanceKm: distanceKm,
      storeRating: storeRating,
      storeReviewCount: storeReviewCount,
      note: note,
      hasConversation: hasConversation,
      hasReviewed: hasReviewed,
      reviewRating: reviewRating,
      reviewComment: reviewComment,
      vehicleTitle: vehicleTitle,
      subcategoryName: subcategoryName,
      subcategoryIsCatchAll: subcategoryIsCatchAll,
      categoryId: categoryId,
      categoryName: categoryName,
      partType: partType,
      requestDetails: requestDetails,
      offerMessage: offerMessage,
    );
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        threadId,
        participantName,
        participantAvatarUrl,
        lastMessage,
        lastMessageIsFromMe,
        unreadCount,
        lastMessageAt,
        createdAt,
        offerId,
        offerStatus,
        searchMatchId,
        declinedAt,
        declineReason,
        cancelledAt,
        cancelSource,
        cancelReason,
        cancelReasonCode,
        deliverySource,
        storeMarkedDeliveredAt,
        consolidationDeadlineAt,
        activeCase,
        hasQuote,
        isInquiry,
        price,
        quantity,
        unitPrice,
        quantityAssumed,
        deliveryCost,
        totalCost,
        spareBrand,
        sparePhotoUrl,
        sparePhotoUrls,
        requestChangedSinceQuote,
        storeLogoUrl,
        storeUserId,
        storeId,
        storePhone,
        storeAddress,
        storeLat,
        storeLng,
        verified,
        hasDelivery,
        distanceKm,
        storeRating,
        storeReviewCount,
        note,
        hasConversation,
        hasReviewed,
        reviewRating,
        reviewComment,
        vehicleTitle,
        subcategoryName,
        subcategoryIsCatchAll,
        categoryId,
        categoryName,
        partType,
        requestDetails,
        offerMessage,
      ];
}
