import '../../../../core/domain/enums/review_target_profile.dart';
import '../../../../core/network/page_metadata.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/reviews_repository.dart';
import '../models/review_model.dart';
import '../models/pending_review_model.dart';
import '../../domain/entities/my_review_status.dart';

class ReviewsRemoteDataSource {
  final DioClient _dioClient;

  ReviewsRemoteDataSource(this._dioClient);

  Future<PaginatedReviews> getReviewsByTarget(
    String targetId, {
    required ReviewTargetProfile profile,
    int page = 1,
    int limit = 10,
  }) async {
    final response = await _dioClient.get(
      '/users/$targetId/reviews',
      queryParameters: {
        'profile': profile.value,
        'page': page,
        'limit': limit,
      },
    );

    final data = response.data;
    final items = (data['items'] as List)
        .map((json) => ReviewModel.fromJson(json as Map<String, dynamic>))
        .toList();

    final metadata =
        PageMetadata.fromResponse(data, page: page, pageSize: limit);
    return PaginatedReviews(
      page: metadata.page,
      pageSize: metadata.pageSize,
      total: metadata.total,
      items: items,
    );
  }

  Future<ReviewModel> createReview({
    String? offerId,
    String? targetId,
    required int rating,
    String? comentario,
  }) async {
    final hasOffer = offerId?.trim().isNotEmpty == true;
    final hasTarget = targetId?.trim().isNotEmpty == true;
    if (hasOffer == hasTarget ||
        (offerId != null && !hasOffer) ||
        (targetId != null && !hasTarget)) {
      throw ArgumentError('Envía exactamente uno de offerId o targetId.');
    }
    final response = await _dioClient.post(
      '/reviews',
      data: {
        if (hasOffer) 'offerId': offerId!.trim(),
        if (hasTarget) 'targetId': targetId!.trim(),
        'rating': rating,
        if (comentario != null && comentario.isNotEmpty)
          'comentario': comentario,
      },
    );
    final rawData = response.data;
    final Map<String, dynamic> json;
    if (rawData is Map<String, dynamic>) {
      json = rawData;
    } else if (rawData is Map) {
      json = Map<String, dynamic>.from(rawData);
    } else {
      // Success response but non-parseable body – return a minimal stub
      return ReviewModel(
        id: '',
        authorId: '',
        targetId: '',
        offerId: offerId,
        rating: rating,
        comentario: comentario,
        createdAt: DateTime.now(),
        authorName: 'Usuario anónimo',
      );
    }
    return ReviewModel.fromJson(json);
  }

  Future<ReviewModel> updateReview(
    String id, {
    int? rating,
    String? comentario,
  }) async {
    final response = await _dioClient.patch(
      '/reviews/$id',
      data: {
        if (rating != null) 'rating': rating,
        if (comentario != null) 'comentario': comentario,
      },
    );
    return ReviewModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<PendingReviewModel>> getPendingReviews() async {
    final response = await _dioClient.get('/reviews/pending');
    final data = response.data as Map<String, dynamic>;
    return (data['items'] as List? ?? const [])
        .map((item) => PendingReviewModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .where((item) => item.targetId.isNotEmpty)
        .toList();
  }

  Future<MyReviewStatus> getMyReview(String targetId,
      {String? offerId, required ReviewTargetProfile profile}) async {
    final response = await _dioClient.get(
      '/reviews/mine/$targetId',
      queryParameters: {
        'profile': profile.value,
        if (offerId != null) 'offerId': offerId
      },
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final reviewData = data['review'];
    if (data['hasReviewed'] != true || reviewData is! Map) {
      return const MyReviewStatus(hasReviewed: false);
    }
    final json = Map<String, dynamic>.from(reviewData);
    json['targetId'] = targetId;
    return MyReviewStatus(
      hasReviewed: true,
      review: ReviewModel.fromJson(json),
    );
  }

  Future<void> dismissPendingReview(String promptId) async {
    await _dioClient.post('/reviews/pending/$promptId/dismiss');
  }

  Future<void> trackProviderContact(
    String providerProfileId,
    String channel,
  ) async {
    await _dioClient.post(
      '/providers/$providerProfileId/contact-clicks',
      data: {'channel': channel},
    );
  }
}
