import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'access_token_context.dart';

final profileTransportGateProvider =
    StateNotifierProvider<ProfileTransportGate, ProfileTransportState>(
        (ref) => ProfileTransportGate());

class ProfileTransportState {
  const ProfileTransportState(
      {this.epoch = 0,
      this.blocked = false,
      this.writes = 0,
      this.userId,
      this.role});
  final int epoch;
  final bool blocked;
  final int writes;
  final String? userId;
  final String? role;
}

class ProfileContextChangedException implements Exception {
  const ProfileContextChangedException();
  @override
  String toString() => 'El perfil cambió. Vuelve a abrir la operación.';
}

/// Prevents old requests and retries from crossing an account/profile boundary.
class ProfileTransportGate extends StateNotifier<ProfileTransportState> {
  ProfileTransportGate() : super(const ProfileTransportState());
  ProfileTransportState get snapshot => state;
  final _requests = <CancelToken, bool>{};
  final _mismatches = StreamController<void>.broadcast();
  Stream<void> get onMismatch => _mismatches.stream;

  bool beginTransition() {
    if (state.blocked || state.writes > 0) return false;
    _block();
    return true;
  }

  void quarantine() {
    if (!state.blocked) {
      _block();
      _mismatches.add(null);
    }
  }

  void _block() {
    state = ProfileTransportState(
        epoch: state.epoch + 1,
        blocked: true,
        userId: state.userId,
        role: state.role);
    for (final request in _requests.keys.toList()) {
      request.cancel(const ProfileContextChangedException());
    }
    _requests.clear();
  }

  void acceptContext({required String userId, required String role}) {
    state = ProfileTransportState(
        epoch: state.epoch,
        userId: userId,
        role: role,
        writes: _requests.values.where((writing) => writing).length);
  }

  void endSession() {
    for (final request in _requests.keys.toList()) {
      request.cancel(const ProfileContextChangedException());
    }
    _requests.clear();
    state = ProfileTransportState(epoch: state.epoch + 1);
  }

  void verifyToken(String token) {
    final claims = AccessTokenContext.read(token);
    if (claims != null &&
        state.userId != null &&
        (claims.userId != state.userId || claims.role != state.role)) {
      quarantine();
    }
  }

  int attach(CancelToken token, {required bool writing}) {
    if (state.blocked) throw const ProfileContextChangedException();
    _requests[token] = writing;
    state = ProfileTransportState(
        epoch: state.epoch,
        userId: state.userId,
        role: state.role,
        writes: _requests.values.where((write) => write).length);
    return state.epoch;
  }

  void release(CancelToken? token) {
    if (token == null || _requests.remove(token) == null) return;
    state = ProfileTransportState(
        epoch: state.epoch,
        blocked: state.blocked,
        userId: state.userId,
        role: state.role,
        writes: _requests.values.where((write) => write).length);
  }

  @override
  void dispose() {
    _mismatches.close();
    super.dispose();
  }
}
