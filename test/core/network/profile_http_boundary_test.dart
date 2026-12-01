import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:guiautomotriz_mobile/core/network/token_refresh_coordinator.dart';
import 'package:guiautomotriz_mobile/core/session/profile_transport_gate.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'profile_credentials_test.dart' show token;

class _Storage extends Mock implements SecureStorage {}

class _Credentials extends Mock implements TokenRefreshCoordinator {}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handle);
  final Future<int> Function(RequestOptions) handle;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? stream,
          Future<void>? cancel) async =>
      ResponseBody.fromString(jsonEncode({'ok': true}), await handle(options),
          headers: {
            Headers.contentTypeHeader: ['application/json']
          });
  @override
  void close({bool force = false}) {}
}

void main() {
  late ProviderContainer container;
  late Dio dio;
  late ProfileTransportGate gate;
  late _Credentials credentials;
  late String access;
  setUp(() {
    final storage = _Storage();
    credentials = _Credentials();
    access = token('STORE');
    when(storage.getToken).thenAnswer((_) async => access);
    late Dio configured;
    final provider =
        Provider<AuthInterceptor>((ref) => AuthInterceptor(ref, configured));
    container = ProviderContainer(overrides: [
      secureStorageProvider.overrideWithValue(storage),
      tokenRefreshCoordinatorProvider.overrideWithValue(credentials)
    ]);
    gate = container.read(profileTransportGateProvider.notifier);
    gate.acceptContext(userId: 'u1', role: 'STORE');
    configured = Dio(BaseOptions(baseUrl: 'https://test.local/'));
    dio = configured;
    dio.interceptors.add(container.read(provider));
  });
  tearDown(() {
    dio.close();
    container.dispose();
  });
  test('old 401 retry is never replayed under the new profile credential',
      () async {
    final refreshing = Completer<String>();
    final started = Completer<void>();
    var requests = 0;
    when(credentials.refreshAccessToken).thenAnswer((_) {
      started.complete();
      return refreshing.future;
    });
    dio.httpClientAdapter = _Adapter((_) async {
      requests++;
      return 401;
    });
    final request = dio.get('offers/o1');
    final rejected = expectLater(request, throwsA(isA<DioException>()));
    await started.future;
    expect(gate.beginTransition(), isTrue);
    access = token('WORKSHOP');
    gate.acceptContext(userId: 'u1', role: 'WORKSHOP');
    refreshing.complete(access);
    await rejected;
    expect(requests, 1);
  });
  test('delayed operation from disposed profile is refused before network',
      () async {
    var requests = 0;
    dio.httpClientAdapter = _Adapter((_) async {
      requests++;
      return 200;
    });
    final oldEpoch = gate.snapshot.epoch;
    gate.beginTransition();
    access = token('WORKSHOP');
    gate.acceptContext(userId: 'u1', role: 'WORKSHOP');
    await expectLater(
        dio.post('uploads/offer-image',
            options: Options(extra: {'profileEpoch': oldEpoch})),
        throwsA(isA<DioException>()));
    expect(requests, 0);
    await dio.get('notifications');
    expect(requests, 1);
  });
  test('in-flight publisher holds the switch gate until completion', () async {
    final started = Completer<void>(), release = Completer<void>();
    dio.httpClientAdapter = _Adapter((_) async {
      started.complete();
      await release.future;
      return 200;
    });
    final request = dio.patch('offers/o1', data: {'message': 'Cotización'});
    await started.future;
    expect(gate.beginTransition(), isFalse);
    release.complete();
    await request;
    expect(gate.beginTransition(), isTrue);
  });
}
