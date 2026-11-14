import '../../../../core/domain/entities/pending_review.dart';

class PendingReviewModel extends PendingReview {
  const PendingReviewModel({
    super.id,
    super.offerId,
    required super.targetId,
    required super.providerProfileId,
    required super.providerName,
    super.providerPhoto,
    super.eligibleAt,
    super.conversationId,
    super.hasReviewed,
    super.reviewId,
    super.reviewRating,
    super.reviewComment,
  });

  factory PendingReviewModel.fromJson(Map<String, dynamic> json) {
    return PendingReviewModel(
      id: json['id']?.toString() ?? '',
      offerId: json['offerId']?.toString(),
      targetId: json['targetId']?.toString() ?? '',
      providerProfileId: json['providerProfileId']?.toString() ?? '',
      providerName: json['providerName']?.toString() ?? 'Tienda',
      providerPhoto: json['providerPhoto']?.toString(),
      eligibleAt: DateTime.tryParse(json['eligibleAt']?.toString() ?? ''),
      conversationId: json['conversationId']?.toString(),
      hasReviewed: json['hasReviewed'] as bool? ?? false,
      reviewId: json['reviewId']?.toString(),
      reviewRating: json['reviewRating'] is num
          ? (json['reviewRating'] as num).toInt()
          : int.tryParse(json['reviewRating']?.toString() ?? ''),
      reviewComment: json['reviewComment']?.toString(),
    );
  }
}
