import '../../features/reviews/domain/usecases/get_pending_reviews_usecase.dart';
import '../../features/reviews/domain/usecases/get_my_review_usecase.dart';
import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../session/session_generation_provider.dart';
import '../../features/reviews/data/datasources/reviews_remote_datasource.dart';
import '../../features/reviews/data/repositories/reviews_repository_impl.dart';
import '../../features/reviews/domain/repositories/reviews_repository.dart';
import '../../features/reviews/domain/usecases/create_review_usecase.dart';
import '../../features/reviews/domain/usecases/get_reviews_usecase.dart';
import '../../features/reviews/domain/usecases/update_review_usecase.dart';
import '../../features/reviews/domain/usecases/track_provider_contact_usecase.dart';

final reviewsRemoteDataSourceProvider = Provider<ReviewsRemoteDataSource>(
    (ref) {
  return ReviewsRemoteDataSource(ref.watch(profileDioClientProvider));
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) {
  return ReviewsRepositoryImpl(ref.watch(reviewsRemoteDataSourceProvider));
}, dependencies: [
  profileGenerationProvider,
  reviewsRemoteDataSourceProvider,
  sessionGenerationProvider
]);

final getReviewsUseCaseProvider = Provider<GetReviewsUseCase>((ref) {
  return GetReviewsUseCase(ref.watch(reviewsRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  reviewsRepositoryProvider,
  sessionGenerationProvider
]);

final createReviewUseCaseProvider = Provider<CreateReviewUseCase>((ref) {
  return CreateReviewUseCase(ref.watch(reviewsRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  reviewsRepositoryProvider,
  sessionGenerationProvider
]);

final updateReviewUseCaseProvider = Provider<UpdateReviewUseCase>((ref) {
  return UpdateReviewUseCase(ref.watch(reviewsRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  reviewsRepositoryProvider,
  sessionGenerationProvider
]);

final trackProviderContactUseCaseProvider =
    Provider<TrackProviderContactUseCase>((ref) {
  return TrackProviderContactUseCase(ref.watch(reviewsRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  reviewsRepositoryProvider,
  sessionGenerationProvider
]);

final getMyReviewUseCaseProvider = Provider<GetMyReviewUseCase>(
    (ref) => GetMyReviewUseCase(ref.watch(reviewsRepositoryProvider)),
    dependencies: [
      profileGenerationProvider,
      reviewsRepositoryProvider,
      sessionGenerationProvider
    ]);

final getPendingReviewsUseCaseProvider = Provider(
    (ref) => GetPendingReviewsUseCase(ref.watch(reviewsRepositoryProvider)),
    dependencies: [reviewsRepositoryProvider]);
