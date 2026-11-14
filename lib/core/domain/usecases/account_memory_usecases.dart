import '../repositories/account_storage.dart';

/// Coordinates the local authentication marker and device-token deduplication.
class AccountSessionMemoryUseCase {
  AccountSessionMemoryUseCase(this.repository);
  final AccountStorage repository;
  Future<bool> hasToken() => repository.hasToken();
  Future<void> clearTokens() => repository.clearTokens();
  Future<bool> isDeviceTokenSynced(
          {required String userId, required String token}) =>
      repository.isDeviceTokenSynced(userId: userId, token: token);
  Future<void> markDeviceTokenSynced(
          {required String userId, required String token}) =>
      repository.markDeviceTokenSynced(userId: userId, token: token);
}

class ReviewMemoryUseCase {
  ReviewMemoryUseCase(this.repository);
  final AccountStorage repository;
  Future<bool> hasContactedProvider(String id) =>
      repository.hasContactedProvider(id);
  Future<void> markProviderContacted(String id) =>
      repository.markProviderContacted(id);
  Future<bool> hasHandledStoreReview(String id) =>
      repository.hasHandledStoreReview(id);
  Future<void> markStoreReviewHandled(String id) =>
      repository.markStoreReviewHandled(id);
}

class OnboardingMemoryUseCase {
  OnboardingMemoryUseCase(this.repository);
  final AccountStorage repository;
  Future<void> markAsSeen() => repository.markOnboardingSeen();
}
