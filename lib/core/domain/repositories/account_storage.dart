/// Account-local persistence contract. No platform or storage plugin types.
abstract class AccountStorage {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> saveRefreshToken(String token);
  Future<String?> getRefreshToken();
  Future<void> saveUserId(String userId);
  Future<String?> getUserId();
  Future<bool> isDeviceTokenSynced({
    required String userId,
    required String token,
  });
  Future<void> markDeviceTokenSynced({
    required String userId,
    required String token,
  });
  Future<void> markProviderContacted(String providerProfileId);
  Future<bool> hasContactedProvider(String providerProfileId);
  Future<void> markStoreReviewHandled(String conversationId);
  Future<bool> hasHandledStoreReview(String conversationId);
  Future<bool> hasToken();
  Future<void> clearTokens();
  Future<String?> getSelectedStoreSeller(String accountId, String storeId);
  Future<void> setSelectedStoreSeller(
      String accountId, String storeId, String? sellerId);
  Future<void> markOnboardingSeen();
  Future<bool> hasSeenOnboarding();
}
