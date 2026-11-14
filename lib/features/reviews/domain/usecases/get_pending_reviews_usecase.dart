import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/entities/pending_review.dart';
import '../repositories/reviews_repository.dart';

class GetPendingReviewsUseCase {
  GetPendingReviewsUseCase(this.repository);
  final ReviewsRepository repository;
  Future<Either<Failure, List<PendingReview>>> call() =>
      repository.getPendingReviews();
}
