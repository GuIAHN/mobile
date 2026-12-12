import '../../../../core/data/models/store_seller_model.dart';
import 'quoted_request_model.dart';
import '../../../../core/data/models/sale_case_model.dart';
import '../../../../core/utils/request_photo_urls.dart';
import '../../domain/entities/chat_thread.dart';
import '../../../../core/domain/enums/service_type.dart';

class ChatThreadModel extends ChatThread {
  const ChatThreadModel({
    required super.id,
    required super.title,
    required super.requestType,
    required super.unreadCount,
    required super.conversationCount,
    required super.lastActivityAt,
    super.createdAt,
    super.isOpen,
    super.isShared,
    super.isGuiaAlly,
    super.clientName,
    super.clientId,
    super.fotoUrl,
    super.photoUrls,
    super.contentVersion,
    super.contentUpdatedAt,
    super.quotedRequestVersion,
    super.quotedRequest,
    super.requestChangedSinceQuote,
    super.canEditQuote,
    super.seller,
    super.canChangeSeller,
    super.details,
    super.partType,
    super.vehicleYear,
    super.vehicleType,
    super.subcategory,
    super.subcategoryId,
    super.subcategoryIsCatchAll,
    super.categoryId,
    super.categoryName,
    super.expiresAt,
    super.isExpired,
    super.soldByAnotherStore,
    super.totalOffersCount,
    super.quotesCount,
    super.questionsCount,
    super.consumerAvatar,
    super.distance,
    super.hasOffer,
    super.offerId,
    super.offerStatus,
    super.consolidationDeadlineAt,
    super.storeMarkedDeliveredAt,
    super.deliverySource,
    super.activeCase,
    super.offerPrice,
    super.quantity,
    super.unitPrice,
    super.quantityAssumed,
    super.deliveryCost,
    super.totalCost,
    super.conversationId,
    super.searchMatchId,
    super.matchState,
    super.declinedAt,
    super.declineReason,
    super.isInquiry,
    super.cancelledAt,
    super.cancelSource,
    super.cancelReason,
    super.cancelReasonCode,
    super.bestOfferPrice,
    super.bestOfferStoreName,
    super.bestOfferStatus,
    super.lastMessage,
  });

  factory ChatThreadModel.fromJson(Map<String, dynamic> json) {
    final vehicle = json['vehicle'] as Map<String, dynamic>?;
    final model = vehicle?['model'] as Map<String, dynamic>?;
    final parsedVehicleType =
        model?['vehicleType'] as String? ?? json['vehicleType'] as String?;
    final subcategory = json['subcategory'];
    final subcategoryMap =
        subcategory is Map ? Map<String, dynamic>.from(subcategory) : null;
    final parent = subcategoryMap?['parent'];
    final parentMap = parent is Map ? Map<String, dynamic>.from(parent) : null;

    return ChatThreadModel(
      id: json['id'] as String,
      title: json['title'] as String,
      requestType: ServiceType.values.firstWhere(
        (e) => e.name == json['requestType'],
        orElse: () => ServiceType.spareParts,
      ),
      unreadCount: json['unreadCount'] as int? ?? 0,
      conversationCount: json['conversationCount'] as int? ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      lastActivityAt: DateTime.parse(
          json['lastActivityAt'] as String? ?? json['createdAt'] as String),
      isShared: json['isShared'] == true,
      isOpen: json['isOpen'] as bool? ??
          (json['requestStatus'] == 'OPEN' || json['status'] == 'OPEN'),
      isGuiaAlly: json['isGuiaAlly'] == true,
      clientName:
          json['clientName'] as String? ?? json['consumerName'] as String?,
      clientId: json['clientId'] as String?,
      fotoUrl: json['fotoUrl'] as String? ?? json['photoUrl'] as String?,
      quantity: int.tryParse(json['quantity']?.toString() ?? '') ?? 1,
      unitPrice: double.tryParse(
          (json['unitPrice'] ?? json['offerUnitPrice'])?.toString() ?? ''),
      quantityAssumed: json['quantityAssumed'] == true,
      photoUrls: requestPhotoUrls(json),
      contentVersion:
          int.tryParse(json['contentVersion']?.toString() ?? '') ?? 1,
      contentUpdatedAt:
          DateTime.tryParse(json['contentUpdatedAt']?.toString() ?? ''),
      quotedRequestVersion: int.tryParse((json['quotedRequestVersion'] ??
                  json['myOffer']?['quotedRequestVersion'])
              ?.toString() ??
          ''),
      quotedRequest: QuotedRequestModel.fromJson(
          json['quotedRequest'] ?? json['myOffer']?['quotedRequest']),
      requestChangedSinceQuote: (json['requestChangedSinceQuote'] ??
              json['myOffer']?['requestChangedSinceQuote']) ==
          true,
      canEditQuote: json['actions']?['canEditQuote'] as bool?,
      seller: StoreSellerModel.optional(
          json['seller'] ?? json['myOffer']?['seller']),
      canChangeSeller: json['actions']?['canChangeSeller'] == true,
      details: json['details'] as String?,
      partType: json['partType'] as String?,
      vehicleYear: json['vehicleYear'] as int? ?? vehicle?['year'] as int?,
      vehicleType: parsedVehicleType,
      subcategory: subcategoryMap?['name']?.toString() ??
          (subcategory is String ? subcategory : null),
      subcategoryId: subcategoryMap?['id']?.toString(),
      subcategoryIsCatchAll: subcategoryMap?['isCatchAll'] as bool? ?? false,
      categoryId: parentMap?['id']?.toString(),
      categoryName: parentMap?['name']?.toString(),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
      isExpired: json['isExpired'] as bool? ?? false,
      soldByAnotherStore: json['soldByAnotherStore'] as bool? ?? false,
      totalOffersCount: json['totalOffersCount'] as int? ??
          json['conversationCount'] as int? ??
          0,
      quotesCount: json['quotesCount'] as int? ?? 0,
      questionsCount: json['questionsCount'] as int? ?? 0,
      consumerAvatar: json['consumerAvatar'] as String?,
      distance: json['distance'] != null
          ? double.tryParse(json['distance'].toString())
          : json['distancia'] != null
              ? double.tryParse(json['distancia'].toString())
              : null,
      hasOffer: json['hasOffer'] as bool? ?? false,
      offerId: json['offerId'] as String?,
      offerStatus: json['offerStatus'] as String?,
      consolidationDeadlineAt:
          DateTime.tryParse(json['consolidationDeadlineAt']?.toString() ?? ''),
      storeMarkedDeliveredAt:
          DateTime.tryParse(json['storeMarkedDeliveredAt']?.toString() ?? ''),
      deliverySource: json['deliverySource'] as String?,
      activeCase: SaleCaseModel.maybeFromJson(json['activeCase']),
      offerPrice: json['offerPrice'] != null
          ? double.tryParse(json['offerPrice'].toString())
          : null,
      deliveryCost: json['deliveryCost'] != null
          ? double.tryParse(json['deliveryCost'].toString())
          : null,
      totalCost: json['totalCost'] != null
          ? double.tryParse(json['totalCost'].toString())
          : null,
      conversationId: json['conversationId'] as String?,
      searchMatchId: json['searchMatchId'] as String?,
      matchState: json['matchState'] as String?,
      declinedAt: json['declinedAt'] != null
          ? DateTime.tryParse(json['declinedAt'].toString())
          : null,
      declineReason: json['declineReason'] as String?,
      isInquiry: json['isInquiry'] as bool? ?? false,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())
          : null,
      cancelSource: json['cancelSource'] as String?,
      cancelReason: json['cancelReason'] as String?,
      cancelReasonCode: json['cancelReasonCode'] as String?,
      bestOfferPrice: json['bestOfferPrice'] != null
          ? double.tryParse(json['bestOfferPrice'].toString())
          : null,
      bestOfferStoreName: json['bestOfferStoreName'] as String?,
      bestOfferStatus: json['bestOfferStatus'] as String?,
      lastMessage: json['lastMessage'] as String?,
    );
  }
}
