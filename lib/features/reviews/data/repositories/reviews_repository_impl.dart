import '../../../../core/domain/enums/review_target_profile.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/review.dart';
import '../../domain/entities/my_review_status.dart';
import '../../../../core/domain/entities/pending_review.dart';
import '../../domain/repositories/reviews_repository.dart';
import '../datasources/reviews_remote_datasource.dart';

class ReviewsRepositoryImpl implements ReviewsRepository {
  final ReviewsRemoteDataSource remoteDataSource;

  ReviewsRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, PaginatedReviews>> getReviewsByTarget(
    String targetId, {
    required ReviewTargetProfile profile,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final paginatedReviews = await remoteDataSource.getReviewsByTarget(
        targetId,
        profile: profile,
        page: page,
        limit: limit,
      );
      return Right(paginatedReviews);
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, Review>> createReview({
    String? offerId,
    String? targetId,
    required int rating,
    String? comentario,
  }) async {
    try {
      final review = await remoteDataSource.createReview(
        offerId: offerId,
        targetId: targetId,
        rating: rating,
        comentario: comentario,
      );
      return Right(review);
    } catch (e) {
      final failure = ErrorMapper.map(e);
      if ((failure is ValidationFailure || failure.code == 422) &&
          failure.message.toLowerCase().contains('must have contacted')) {
        return const Left(ValidationFailure(
            message:
                'Antes de publicar, contacta al taller o mecánico con Llamar o WhatsApp desde su ficha en la app.'));
      }
      return Left(failure);
    }
  }

  @override
  Future<Either<Failure, Review>> updateReview(
    String id, {
    int? rating,
    String? comentario,
  }) async {
    try {
      final review = await remoteDataSource.updateReview(
        id,
        rating: rating,
        comentario: comentario,
      );
      return Right(review);
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, List<PendingReview>>> getPendingReviews() async {
    try {
      return Right(await remoteDataSource.getPendingReviews());
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, MyReviewStatus>> getMyReview(String targetId,
      {String? offerId, required ReviewTargetProfile profile}) async {
    try {
      return Right(await remoteDataSource.getMyReview(targetId,
          offerId: offerId, profile: profile));
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, void>> dismissPendingReview(String promptId) async {
    try {
      await remoteDataSource.dismissPendingReview(promptId);
      return const Right(null);
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, void>> trackProviderContact(
    String providerProfileId,
    String channel,
  ) async {
    try {
      await remoteDataSource.trackProviderContact(providerProfileId, channel);
      return const Right(null);
    } catch (e) {
      return Left(ErrorMapper.map(e));
    }
  }
}
