import '../../../../core/domain/enums/review_target_profile.dart';
import 'package:dartz/dartz.dart';

import '../../../../core/domain/entities/paged_result.dart';
import '../../../../core/error/failures.dart';
import '../entities/review.dart';
import '../entities/my_review_status.dart';
import '../../../../core/domain/entities/pending_review.dart';

class PaginatedReviews extends PagedResult<Review> {
  const PaginatedReviews(
      {required super.items, super.page, super.pageSize, super.total});
}

abstract class ReviewsRepository {
  Future<Either<Failure, PaginatedReviews>> getReviewsByTarget(
    String targetId, {
    required ReviewTargetProfile profile,
    int page = 1,
    int limit = 10,
  });

  Future<Either<Failure, Review>> createReview({
    String? offerId,
    String? targetId,
    required int rating,
    String? comentario,
  });

  Future<Either<Failure, Review>> updateReview(
    String id, {
    int? rating,
    String? comentario,
  });

  Future<Either<Failure, List<PendingReview>>> getPendingReviews();

  Future<Either<Failure, MyReviewStatus>> getMyReview(String targetId,
      {String? offerId, required ReviewTargetProfile profile});

  Future<Either<Failure, void>> dismissPendingReview(String promptId);

  Future<Either<Failure, void>> trackProviderContact(
    String providerProfileId,
    String channel,
  );
}
