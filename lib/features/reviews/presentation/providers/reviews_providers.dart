export '../../../../shared/review_gate/pending_reviews_provider.dart';
import '../../../../core/di/review_dependencies.dart';
export '../../../../core/di/review_dependencies.dart';
import '../../domain/repositories/reviews_repository.dart';
import '../../../../core/domain/enums/review_target_profile.dart';
import '../../../../core/domain/entities/review_target.dart';
export '../../../../core/domain/enums/review_target_profile.dart';
export '../../../../core/domain/entities/review_target.dart';
import '../../../../core/session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/paged_list_notifier.dart';
import '../../domain/entities/review.dart';
import '../../../../core/di/account_session_dependencies.dart';
import '../../../../core/session/session_generation_provider.dart';
import '../../domain/entities/my_review_status.dart';
import '../../domain/usecases/create_review_usecase.dart';
import '../../domain/usecases/update_review_usecase.dart';

// ── Dependencies ─────────────────────────────────────────────────────────────

// ── State Providers ──────────────────────────────────────────────────────────

final reviewsProvider = FutureProvider.family
    .autoDispose<PaginatedReviews, ReviewTarget>((ref, target) async {
  final useCase = ref.watch(getReviewsUseCaseProvider);
  final result =
      await useCase(target.userId, profile: target.profile, page: 1, limit: 20);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (paginated) => paginated,
  );
}, dependencies: [
  profileGenerationProvider,
  getReviewsUseCaseProvider,
  sessionGenerationProvider
]);

final paginatedReviewsProvider = AsyncNotifierProvider.autoDispose.family<
        PagedListNotifier<Review, ReviewTarget>,
        PagedListState<Review>,
        ReviewTarget>(
    () => PagedListNotifier(
          firstPage: (ref, targetId) =>
              ref.watch(reviewsProvider(targetId).future),
          nextPage: (ref, targetId, page, pageSize) async {
            final result = await ref.read(getReviewsUseCaseProvider)(
                targetId.userId,
                profile: targetId.profile,
                page: page,
                limit: pageSize);
            return result.fold(
                (failure) => throw Exception(failure.message), (page) => page);
          },
          idOf: (review) => review.id,
        ),
    dependencies: [
      profileGenerationProvider,
      getReviewsUseCaseProvider,
      reviewsProvider,
      sessionGenerationProvider
    ]);

typedef MyReviewKey = ({
  String targetId,
  String? offerId,
  ReviewTargetProfile profile
});

final myReviewProvider = FutureProvider.family
    .autoDispose<MyReviewStatus, MyReviewKey>((ref, key) async {
  ref.watch(sessionGenerationProvider);
  final result = await ref.watch(getMyReviewUseCaseProvider)(key.targetId,
      offerId: key.offerId, profile: key.profile);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (status) => status,
  );
}, dependencies: [
  profileGenerationProvider,
  getMyReviewUseCaseProvider,
  sessionGenerationProvider
]);

final hasContactedProviderProvider = FutureProvider.family
    .autoDispose<bool, String>((ref, providerProfileId) async {
  ref.watch(sessionGenerationProvider);
  return ref
      .watch(reviewMemoryUseCaseProvider)
      .hasContactedProvider(providerProfileId);
}, dependencies: [
  profileGenerationProvider,
  reviewMemoryUseCaseProvider,
  sessionGenerationProvider
]);

final handledStoreReviewProvider = FutureProvider.family
    .autoDispose<bool, String>((ref, conversationId) async {
  ref.watch(sessionGenerationProvider);
  return ref
      .watch(reviewMemoryUseCaseProvider)
      .hasHandledStoreReview(conversationId);
}, dependencies: [
  profileGenerationProvider,
  reviewMemoryUseCaseProvider,
  sessionGenerationProvider
]);

Future<void> markStoreReviewHandled(
  WidgetRef ref,
  String conversationId,
) async {
  await ref
      .read(reviewMemoryUseCaseProvider)
      .markStoreReviewHandled(conversationId);
  ref.invalidate(handledStoreReviewProvider(conversationId));
}

Future<bool> registerProviderContact(
  WidgetRef ref, {
  required String providerProfileId,
  required String channel,
}) async {
  final storage = ref.read(reviewMemoryUseCaseProvider);
  final result = await ref.read(trackProviderContactUseCaseProvider)(
      providerProfileId, channel);
  return result.fold<Future<bool>>(
    (_) async => false,
    (_) async {
      await storage.markProviderContacted(providerProfileId);
      if (ref.context.mounted) {
        ref.invalidate(hasContactedProviderProvider(providerProfileId));
      }
      return true;
    },
  );
}

// ── Action Providers ─────────────────────────────────────────────────────────

class CreateReviewNotifier extends StateNotifier<AsyncValue<void>> {
  final CreateReviewUseCase _createReviewUseCase;
  final UpdateReviewUseCase _updateReviewUseCase;

  CreateReviewNotifier(this._createReviewUseCase, this._updateReviewUseCase)
      : super(const AsyncValue.data(null));

  Future<bool> createReview({
    String? offerId,
    String? targetId,
    required int rating,
    String? comentario,
  }) async {
    state = const AsyncValue.loading();
    final result = await _createReviewUseCase(
      offerId: offerId,
      targetId: targetId,
      rating: rating,
      comentario: comentario,
    );

    if (!mounted) return false;
    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }

  Future<bool> updateReview({
    required String reviewId,
    required int rating,
    String? comentario,
  }) async {
    state = const AsyncValue.loading();
    final result = await _updateReviewUseCase(
      reviewId,
      rating: rating,
      comentario: comentario,
    );
    if (!mounted) return false;
    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        state = const AsyncValue.data(null);
        return true;
      },
    );
  }
}

final createReviewProvider =
    StateNotifierProvider.autoDispose<CreateReviewNotifier, AsyncValue<void>>(
        (ref) {
  ref.watch(sessionGenerationProvider);
  return CreateReviewNotifier(
    ref.watch(createReviewUseCaseProvider),
    ref.watch(updateReviewUseCaseProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  createReviewUseCaseProvider,
  sessionGenerationProvider,
  updateReviewUseCaseProvider
]);
