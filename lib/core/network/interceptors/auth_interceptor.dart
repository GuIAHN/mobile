import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../storage/secure_storage.dart';
import '../../session/profile_transport_gate.dart';
import '../api_endpoints.dart';
import '../token_refresh_coordinator.dart';

/// Adds the access token and retries a 401 after the shared single-flight
/// refresh coordinator rotates credentials. WebSocket and HTTP refreshes use
/// the same coordinator, so they cannot invalidate each other's refresh token.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(Ref ref, this._dio)
      : _storage = ref.read(secureStorageProvider),
        _credentials = ref.read(tokenRefreshCoordinatorProvider),
        _gate = ref.read(profileTransportGateProvider.notifier);

  final SecureStorage _storage;
  final TokenRefreshCoordinator _credentials;
  final ProfileTransportGate _gate;
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final gate = _gate;
    try {
      if (!_isShared(options.path)) {
        final prior = options.extra['profileEpoch'];
        if (prior != null && prior != gate.snapshot.epoch) {
          throw const ProfileContextChangedException();
        }
        options.cancelToken ??= CancelToken();
        options.extra['profileEpoch'] = gate.attach(options.cancelToken!,
            writing: !{'GET', 'HEAD', 'OPTIONS'}
                .contains(options.method.toUpperCase()));
      }
      final token = await _storage.getToken();
      if (token != null && token.isNotEmpty) {
        gate.verifyToken(token);
        options.headers['Authorization'] = 'Bearer $token';
      }
      if (!_isShared(options.path) &&
          (gate.snapshot.blocked ||
              options.extra['profileEpoch'] != gate.snapshot.epoch)) {
        throw const ProfileContextChangedException();
      }
      handler.next(options);
    } catch (error) {
      gate.release(options.cancelToken);
      handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: error));
    }
  }

  bool _isShared(String path) {
    final normalized = path.replaceFirst(RegExp(r'^/'), '');
    return normalized.startsWith('auth/') ||
        normalized == 'users/me' ||
        normalized.startsWith('users/me/profiles') ||
        normalized.startsWith('notifications') ||
        normalized.contains('device-token');
  }

  bool _isStale(RequestOptions options) {
    if (_isShared(options.path)) return false;
    final state = _gate.snapshot;
    return state.blocked || options.extra['profileEpoch'] != state.epoch;
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _gate.release(response.requestOptions.cancelToken);
    if (_isStale(response.requestOptions)) {
      handler.reject(DioException(
          requestOptions: response.requestOptions,
          type: DioExceptionType.cancel,
          error: const ProfileContextChangedException()));
    } else {
      handler.next(response);
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    _gate.release(err.requestOptions.cancelToken);
    if (_isStale(err.requestOptions)) return handler.next(err);
    if (err.response?.statusCode == 404 && _isMissingUser(err)) {
      await _credentials.invalidateSession();
      return handler.next(err);
    }
    if (err.response?.statusCode != 401 ||
        _isAuthenticationEndpoint(err.requestOptions.path) ||
        err.requestOptions.extra['authRetried'] == true) {
      return handler.next(err);
    }

    try {
      final accessToken = await _credentials.refreshAccessToken();
      if (_isStale(err.requestOptions)) return handler.next(err);
      err.requestOptions.extra['authRetried'] = true;
      err.requestOptions.headers['Authorization'] = 'Bearer $accessToken';
      handler.resolve(await _dio.fetch(err.requestOptions));
    } on SessionInvalidatedException {
      handler.next(err);
    } on ProfileContextChangedException {
      handler.next(err);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } on TokenRefreshUnavailableException {
      // Preserve the original response. A transient refresh outage must not
      // erase a valid session; the next request/socket retry can recover.
      handler.next(err);
    }
  }

  bool _isAuthenticationEndpoint(String path) {
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    return {
      ApiEndpoints.login,
      ApiEndpoints.socialLogin,
      ApiEndpoints.register,
      ApiEndpoints.refreshToken,
      ApiEndpoints.changePassword,
    }.contains(normalized);
  }

  bool _isMissingUser(DioException error) {
    final responseData = error.response?.data;
    if (responseData is Map<String, dynamic>) {
      final message = responseData['message'];
      return message == 'User not found' ||
          (message is List && message.contains('User not found'));
    }
    return responseData is String && responseData.contains('User not found');
  }
}
