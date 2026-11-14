import '../domain/repositories/session_lifecycle.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import '../session/access_token_context.dart';
import '../session/profile_transport_gate.dart';
import 'api_endpoints.dart';

final tokenRefreshCoordinatorProvider =
    Provider<TokenRefreshCoordinator>((ref) {
  final coordinator = TokenRefreshCoordinator(
    ref.watch(secureStorageProvider),
    onTokenStored: ref.read(profileTransportGateProvider.notifier).verifyToken,
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

class SessionInvalidatedException implements Exception {
  const SessionInvalidatedException();
}

class TokenRefreshUnavailableException implements Exception {
  const TokenRefreshUnavailableException();
}

/// Owns refresh-token rotation for every transport. Calls are single-flight:
/// a simultaneous HTTP 401 and WebSocket expiry share one network request and
/// therefore cannot race refresh-token rotation.
class TokenRefreshCoordinator implements SessionLifecycle {
  TokenRefreshCoordinator(SecureStorage storage, {Dio? dio, this.onTokenStored})
      : _storage = storage,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout:
                    const Duration(milliseconds: AppConfig.connectTimeoutMs),
                receiveTimeout:
                    const Duration(milliseconds: AppConfig.receiveTimeoutMs),
                sendTimeout:
                    const Duration(milliseconds: AppConfig.sendTimeoutMs),
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  final SecureStorage _storage;
  final Dio _dio;
  final _sessionInvalidatedController = StreamController<void>.broadcast();
  Future<String>? _inFlight;
  Future<void> _queue = Future.value();
  int _sessionEpoch = 0;
  final void Function(String)? onTokenStored;

  Future<T> _exclusive<T>(Future<T> Function(int epoch) operation) {
    final epoch = _sessionEpoch;
    final next = _queue.then((_) {
      _checkEpoch(epoch);
      return operation(epoch);
    });
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  void _checkEpoch(int epoch) {
    if (epoch != _sessionEpoch) throw const SessionInvalidatedException();
  }

  /// Invalidate queued credential writes before clearing storage at logout.
  @override
  Future<void> endSession() {
    _sessionEpoch++;
    return _queue;
  }

  Map<String, dynamic> _body(Object? root) {
    final body = root is Map && root['data'] is Map ? root['data'] : root;
    if (body is! Map) {
      throw const FormatException('Respuesta de perfil inválida');
    }
    return Map<String, dynamic>.from(body);
  }

  Future<Map<String, dynamic>> _profileRequest(String path, int epoch,
      {String? profile}) async {
    Future<Response<Object?>> request() async {
      final token = await _storage.getToken();
      _checkEpoch(epoch);
      final options = Options(headers: {'Authorization': 'Bearer $token'});
      return profile == null
          ? _dio.get<Object?>(path, options: options)
          : _dio.post<Object?>(path,
              data: {'profile': profile}, options: options);
    }

    try {
      return _body((await request()).data);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      await _refresh(epoch);
      return _body((await request()).data);
    }
  }

  Future<void> _selectProfile(String profile, String userId, int epoch) async {
    final body = await _profileRequest('users/me/profiles/switch', epoch,
        profile: profile);
    _checkEpoch(epoch);
    final token = body['accessToken'];
    final context = token is String ? AccessTokenContext.read(token) : null;
    if (context == null ||
        context.userId != userId ||
        context.role != profile ||
        body['active'] != profile) {
      throw const FormatException(
          'La credencial no corresponde al perfil solicitado');
    }
    await _storage.saveToken(token as String);
    _checkEpoch(epoch);
    onTokenStored?.call(token);
  }

  Future<Map<String, dynamic>> _synchronize(String userId, int epoch) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final user = await _profileRequest('users/me', epoch);
      _checkEpoch(epoch);
      if (user['id'] != userId) throw const SessionInvalidatedException();
      final role = user['userType'] ?? user['role'];
      final profiles = user['profiles'];
      final active = profiles is Map ? profiles['active'] : null;
      final context = AccessTokenContext.read(await _storage.getToken() ?? '');
      _checkEpoch(epoch);
      if (context?.userId == userId &&
          context?.role == role &&
          (active == null || active == role)) {
        return user;
      }
      if (role != 'STORE' && role != 'WORKSHOP') {
        throw const FormatException('Perfil activo inconsistente');
      }
      await _selectProfile(role as String, userId, epoch);
    }
    throw const FormatException(
        'El perfil cambió en otro dispositivo. Reintenta la sincronización');
  }

  Future<Map<String, dynamic>> switchProfile(String profile,
          {required String userId}) =>
      _exclusive((epoch) async {
        await _selectProfile(profile, userId, epoch);
        return _synchronize(userId, epoch);
      });

  Future<Map<String, dynamic>> synchronizeProfile({required String userId}) =>
      _exclusive((epoch) => _synchronize(userId, epoch));
  bool _invalidated = false;

  @override
  Stream<void> get onSessionInvalidated => _sessionInvalidatedController.stream;

  Future<String> refreshAccessToken() {
    return _inFlight ??=
        _exclusive(_refresh).whenComplete(() => _inFlight = null);
  }

  Future<void> invalidateSession() async {
    _sessionEpoch++;
    await _queue;
    await _invalidateSession();
  }

  /// Re-arms invalidation notifications after login/session restoration. A
  /// second terminal failure must be observable even if no refresh happened
  /// between the two authenticated sessions.
  @override
  void markSessionActive() {
    _invalidated = false;
  }

  Future<String> _refresh(int epoch) async {
    final refreshToken = await _storage.getRefreshToken();
    _checkEpoch(epoch);
    if (refreshToken == null || refreshToken.isEmpty) {
      await _invalidateSession();
      throw const SessionInvalidatedException();
    }

    try {
      final response = await _dio.post<Object?>(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );
      _checkEpoch(epoch);
      final root = response.data;
      final body = root is Map && root['data'] is Map ? root['data'] : root;
      if (body is! Map) {
        await _invalidateSession();
        throw const SessionInvalidatedException();
      }

      final accessToken = body['accessToken'];
      final rotatedRefreshToken = body['refreshToken'];
      if (accessToken is! String || accessToken.isEmpty) {
        await _invalidateSession();
        throw const SessionInvalidatedException();
      }

      await _storage.saveToken(accessToken);
      if (rotatedRefreshToken is String && rotatedRefreshToken.isNotEmpty) {
        await _storage.saveRefreshToken(rotatedRefreshToken);
      }
      _checkEpoch(epoch);
      onTokenStored?.call(accessToken);
      _invalidated = false;
      return accessToken;
    } on SessionInvalidatedException {
      rethrow;
    } on DioException catch (error) {
      _checkEpoch(epoch);
      final status = error.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        await _invalidateSession();
        throw const SessionInvalidatedException();
      }
      throw const TokenRefreshUnavailableException();
    } catch (_) {
      throw const TokenRefreshUnavailableException();
    }
  }

  Future<void> _invalidateSession() async {
    _sessionEpoch++;
    await _storage.clearTokens();
    if (_invalidated) return;
    _invalidated = true;
    _sessionInvalidatedController.add(null);
  }

  void dispose() {
    _sessionInvalidatedController.close();
  }
}
