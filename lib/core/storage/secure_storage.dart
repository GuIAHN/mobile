import '../domain/repositories/account_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Proveedor global de [SecureStorage].
final secureStorageProvider = Provider<SecureStorage>((ref) {
  return SecureStorage();
});

/// Wrapper sobre [FlutterSecureStorage] para gestionar tokens JWT de forma segura.
/// Es el ÚNICO lugar de la app donde se persisten datos sensibles.
class SecureStorage implements AccountStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      // If Android restored encrypted preferences without their Keystore key,
      // discard the unreadable values instead of blocking app startup.
      resetOnError: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // ── Claves ───────────────────────────────────────────────────────────────
  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUserId = 'user_id';
  static const _keySyncedDeviceToken = 'synced_device_token';
  static const _keySyncedDeviceUserId = 'synced_device_user_id';
  static const _contactedProviderPrefix = 'review_contacted_provider';
  static const _handledStoreReviewPrefix = 'handled_store_review';

  // ── Access Token ─────────────────────────────────────────────────────────

  @override
  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyAccessToken, value: token);
  }

  @override
  Future<String?> getToken() async {
    return _storage.read(key: _keyAccessToken);
  }

  // ── Refresh Token ─────────────────────────────────────────────────────────

  @override
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _keyRefreshToken, value: token);
  }

  @override
  Future<String?> getRefreshToken() async {
    return _storage.read(key: _keyRefreshToken);
  }

  // ── User ID ──────────────────────────────────────────────────────────────

  @override
  Future<void> saveUserId(String userId) async {
    await _storage.write(key: _keyUserId, value: userId);
  }

  @override
  Future<String?> getUserId() async {
    return _storage.read(key: _keyUserId);
  }

  // ── Push token synchronization ────────────────────────────────────────────

  @override
  Future<bool> isDeviceTokenSynced({
    required String userId,
    required String token,
  }) async {
    final values = await Future.wait([
      _storage.read(key: _keySyncedDeviceUserId),
      _storage.read(key: _keySyncedDeviceToken),
    ]);
    return values[0] == userId && values[1] == token;
  }

  @override
  Future<void> markDeviceTokenSynced({
    required String userId,
    required String token,
  }) async {
    await Future.wait([
      _storage.write(key: _keySyncedDeviceUserId, value: userId),
      _storage.write(key: _keySyncedDeviceToken, value: token),
    ]);
  }

  Future<String?> _contactedProviderKey(String providerProfileId) async {
    final userId = await getUserId();
    if (userId == null || userId.isEmpty) return null;
    return '${_contactedProviderPrefix}_${userId}_$providerProfileId';
  }

  @override
  Future<void> markProviderContacted(String providerProfileId) async {
    final key = await _contactedProviderKey(providerProfileId);
    if (key != null) await _storage.write(key: key, value: 'true');
  }

  @override
  Future<bool> hasContactedProvider(String providerProfileId) async {
    final key = await _contactedProviderKey(providerProfileId);
    if (key == null) return false;
    return await _storage.read(key: key) == 'true';
  }

  Future<String?> _handledStoreReviewKey(String conversationId) async {
    final userId = await getUserId();
    if (userId == null || userId.isEmpty) return null;
    return '${_handledStoreReviewPrefix}_${userId}_$conversationId';
  }

  @override
  Future<void> markStoreReviewHandled(String conversationId) async {
    final key = await _handledStoreReviewKey(conversationId);
    if (key != null) await _storage.write(key: key, value: 'true');
  }

  @override
  Future<bool> hasHandledStoreReview(String conversationId) async {
    final key = await _handledStoreReviewKey(conversationId);
    if (key == null) return false;
    return await _storage.read(key: key) == 'true';
  }

  // ── Utilidades ───────────────────────────────────────────────────────────

  /// Verifica si hay un token de acceso guardado.
  @override
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Elimina todos los tokens (logout).
  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _clearSelectedSellers(),
      _storage.delete(key: _keyAccessToken),
      _storage.delete(key: _keyRefreshToken),
      _storage.delete(key: _keyUserId),
      _storage.delete(key: _keySyncedDeviceToken),
      _storage.delete(key: _keySyncedDeviceUserId),
    ]);
  }

  static const _selectedSellerPrefix = 'store_seller_';
  Future<void> _sellerWork = Future.value();
  int _sellerEpoch = 0;
  Future<T> _sellerOperation<T>(Future<T> Function() action) {
    final result = _sellerWork.then((_) => action());
    _sellerWork =
        result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  @override
  Future<String?> getSelectedStoreSeller(String accountId, String storeId) =>
      _sellerOperation(() =>
          _storage.read(key: '$_selectedSellerPrefix${accountId}_$storeId'));
  @override
  Future<void> setSelectedStoreSeller(
      String accountId, String storeId, String? sellerId) {
    final epoch = _sellerEpoch;
    return _sellerOperation(() async {
      if (epoch != _sellerEpoch) return;
      final key = '$_selectedSellerPrefix${accountId}_$storeId';
      if (sellerId == null) {
        await _storage.delete(key: key);
      } else {
        await _storage.write(key: key, value: sellerId);
      }
    });
  }

  Future<void> _clearSelectedSellers() {
    _sellerEpoch++;
    return _sellerOperation(() async {
      final values = await _storage.readAll();
      await Future.wait(values.keys
          .where((key) => key.startsWith(_selectedSellerPrefix))
          .toList()
          .map((key) => _storage.delete(key: key)));
    });
  }

  // ── Onboarding ──────────────────────────────────────────────────────────
  static const _keyOnboardingSeen = 'onboarding_seen';

  /// Marca el onboarding como visto.
  @override
  Future<void> markOnboardingSeen() async {
    await _storage.write(key: _keyOnboardingSeen, value: 'true');
  }

  /// Verifica si el usuario ya vio el onboarding.
  @override
  Future<bool> hasSeenOnboarding() async {
    final value = await _storage.read(key: _keyOnboardingSeen);
    return value == 'true';
  }
}
