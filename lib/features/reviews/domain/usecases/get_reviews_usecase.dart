import '../../../../core/domain/enums/review_target_profile.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../repositories/reviews_repository.dart';

class GetReviewsUseCase {
  final ReviewsRepository repository;

  GetReviewsUseCase(this.repository);

  Future<Either<Failure, PaginatedReviews>> call(
    String targetId, {
    required ReviewTargetProfile profile,
    int page = 1,
    int limit = 10,
  }) {
    return repository.getReviewsByTarget(
      targetId,
      profile: profile,
      page: page,
      limit: limit,
    );
  }
}
