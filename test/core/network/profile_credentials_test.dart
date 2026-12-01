import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/token_refresh_coordinator.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';

class _Storage extends Mock implements SecureStorage {}

String token(String role, {String id = 'u1'}) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode({
          'sub': id,
          'role': role
        })))}.signature';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handle);
  final Future<Map<String, dynamic>> Function(RequestOptions) handle;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? stream,
          Future<void>? cancel) async =>
      ResponseBody.fromString(jsonEncode({'data': await handle(options)}), 200,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          });
  @override
  void close({bool force = false}) {}
}

void main() {
  late _Storage storage;
  late Dio dio;
  late TokenRefreshCoordinator coordinator;
  late String access;
  late String refresh;
  late String active;
  late List<String> calls;
  Map<String, dynamic> me() => {
        'id': 'u1',
        'email': 'u@test.com',
        'userType': active,
        'profiles': {
          'active': active,
          'store': {'id': 's1'},
          'workshop': {'id': 'w1', 'verified': false}
        }
      };
  setUp(() {
    storage = _Storage();
    access = token('STORE');
    refresh = 'refresh-original';
    active = 'STORE';
    calls = [];
    when(storage.getToken).thenAnswer((_) async => access);
    when(storage.getRefreshToken).thenAnswer((_) async => refresh);
    when(() => storage.saveToken(any())).thenAnswer((call) async {
      access = call.positionalArguments.first;
    });
    when(() => storage.saveRefreshToken(any())).thenAnswer((call) async {
      refresh = call.positionalArguments.first;
    });
    when(storage.clearTokens).thenAnswer((_) async {});
    dio = Dio(BaseOptions(baseUrl: 'https://test.local/api/'));
    coordinator = TokenRefreshCoordinator(storage, dio: dio);
  });
  tearDown(() {
    coordinator.dispose();
    dio.close();
  });

  test('switch saves access only, then verifies fresh /me', () async {
    dio.httpClientAdapter = _Adapter((options) async {
      calls.add(options.path);
      if (options.path.endsWith('/switch')) {
        expect(options.data, {'profile': 'WORKSHOP'});
        active = 'WORKSHOP';
        return {'active': active, 'accessToken': token(active)};
      }
      expect(options.headers['Authorization'], 'Bearer ${token('WORKSHOP')}');
      return me();
    });
    final user = await coordinator.switchProfile('WORKSHOP', userId: 'u1');
    expect(user['userType'], 'WORKSHOP');
    expect(calls, ['users/me/profiles/switch', 'users/me']);
    expect(refresh, 'refresh-original');
    verifyNever(() => storage.saveRefreshToken(any()));
    verifyNever(storage.clearTokens);
  });

  test(
      'refresh in flight is serialized before switch; stale role cannot overwrite new access',
      () async {
    final started = Completer<void>();
    final release = Completer<void>();
    dio.httpClientAdapter = _Adapter((options) async {
      calls.add(options.path);
      if (options.path == 'auth/refresh') {
        started.complete();
        await release.future;
        return {
          'accessToken': token('STORE'),
          'refreshToken': 'refresh-rotated'
        };
      }
      if (options.path.endsWith('/switch')) {
        active = 'WORKSHOP';
        return {'active': active, 'accessToken': token(active)};
      }
      return me();
    });
    final refreshing = coordinator.refreshAccessToken();
    await started.future;
    final switching = coordinator.switchProfile('WORKSHOP', userId: 'u1');
    await pumpEventQueue();
    expect(calls, ['auth/refresh']);
    release.complete();
    await refreshing;
    await switching;
    expect(calls, ['auth/refresh', 'users/me/profiles/switch', 'users/me']);
    expect(access, token('WORKSHOP'));
    expect(refresh, 'refresh-rotated');
  });

  test('peer profile change reconciles access without rotating refresh',
      () async {
    active = 'WORKSHOP';
    dio.httpClientAdapter = _Adapter((options) async {
      calls.add(options.path);
      if (options.path.endsWith('/switch')) {
        return {'active': active, 'accessToken': token(active)};
      }
      return me();
    });
    await coordinator.synchronizeProfile(userId: 'u1');
    expect(access, token('WORKSHOP'));
    expect(calls, ['users/me', 'users/me/profiles/switch', 'users/me']);
    verifyNever(() => storage.saveRefreshToken(any()));
  });

  test('rejects a switch credential for a different account before storing it',
      () async {
    dio.httpClientAdapter = _Adapter((_) async =>
        {'active': 'WORKSHOP', 'accessToken': token('WORKSHOP', id: 'other')});
    await expectLater(coordinator.switchProfile('WORKSHOP', userId: 'u1'),
        throwsFormatException);
    expect(access, token('STORE'));
  });

  test('logout invalidates in-flight and queued credential writes', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    dio.httpClientAdapter = _Adapter((_) async {
      started.complete();
      await release.future;
      return {'accessToken': token('STORE'), 'refreshToken': 'must-not-save'};
    });
    final refreshing = coordinator.refreshAccessToken();
    final rejected =
        expectLater(refreshing, throwsA(isA<SessionInvalidatedException>()));
    await started.future;
    final drain = coordinator.endSession();
    release.complete();
    await rejected;
    await drain;
    verifyNever(() => storage.saveToken(any()));
    verifyNever(() => storage.saveRefreshToken(any()));
  });
}
