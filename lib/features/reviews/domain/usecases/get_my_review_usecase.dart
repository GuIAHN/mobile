import 'package:dartz/dartz.dart';
import '../../../../core/domain/enums/review_target_profile.dart';
import '../../../../core/error/failures.dart';
import '../entities/my_review_status.dart';
import '../repositories/reviews_repository.dart';

class GetMyReviewUseCase {
  GetMyReviewUseCase(this.repository);
  final ReviewsRepository repository;
  Future<Either<Failure, MyReviewStatus>> call(String targetId,
          {String? offerId, required ReviewTargetProfile profile}) =>
      repository.getMyReview(targetId, offerId: offerId, profile: profile);
}
