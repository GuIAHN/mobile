import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/di/review_dependencies.dart';
import '../../core/domain/entities/pending_review.dart';
import '../../core/session/profile_generation_provider.dart';
import '../../core/session/session_generation_provider.dart';
import '../../core/providers/cache_for.dart';

final pendingReviewsProvider =
    FutureProvider.autoDispose<List<PendingReview>>((ref) async {
  ref.watch(sessionGenerationProvider);
  final result = await ref.watch(getPendingReviewsUseCaseProvider)();
  final items = result.fold(
    (failure) => throw Exception(failure.message),
    (items) => items,
  );
  // Keep only successful responses. Transient failures should be retried on
  // the next visit instead of remaining warm for the whole cache window.
  ref.cacheFor(const Duration(minutes: 2));
  return items;
}, dependencies: [
  profileGenerationProvider,
  getPendingReviewsUseCaseProvider,
  sessionGenerationProvider
]);
