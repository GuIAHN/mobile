import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:guiautomotriz_mobile/core/network/interceptors/response_unwrap_interceptor.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/shared_request/data/received_searches_api.dart';
import 'package:guiautomotriz_mobile/features/shared_request/domain/shared_request.dart';

void main() {
  final token = 'A' * 43;
  late HttpServer server;
  late ReceivedSearchesApi reader;
  late Dio dio;
  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    dio = Dio(BaseOptions(
        baseUrl: 'http://127.0.0.1:${server.port}/api/',
        headers: {'Authorization': 'Bearer fixture'}));
    dio.interceptors.add(ResponseUnwrapInterceptor());
    reader = ReceivedSearchesApi(dio);
  });
  tearDown(() async {
    dio.close(force: true);
    await server.close(force: true);
  });

  test(
      'reads the saved projection with the active session and preserves public quote amounts',
      () async {
    server.listen((req) async {
      expect(req.uri.path, '/api/me/shared-searches/$token');
      expect(req.uri.queryParameters, {'page': '2'});
      expect(req.headers.value('authorization'), 'Bearer fixture');
      for (final h in ['cookie', 'referer', 'x-api-key']) {
        expect(req.headers.value(h), isNull);
      }
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'code': 200,
        'data': {
          'request': {
            'subcategory': 'Pastillas',
            'vehicle': {'brand': 'Toyota', 'model': 'Corolla', 'year': 2011},
            'quantity': 2,
            'status': 'CLOSED',
            'photoUrls': [
              '/uploads/a.jpg',
              'javascript:alert(1)',
              'https://user@example.com/private'
            ]
          },
          'quotes': {
            'page': 2,
            'pageSize': 20,
            'total': 21,
            'items': [
              {
                'storeAlias': 'Tienda 1',
                'quantity': 2,
                'unitPrice': null,
                'price': 30,
                'deliveryCost': 0,
                'totalCost': 30,
                'isHistorical': true,
                'requestChangedSinceQuote': true
              }
            ]
          }
        }
      }));
      await req.response.close();
    });
    final result = await reader.read(token, page: 2);
    expect(result.vehicle, 'Toyota Corolla 2011');
    expect(result.photos, ['http://127.0.0.1:${server.port}/uploads/a.jpg']);
    expect(result.page, 2);
    expect(result.hasNext, isFalse);
    expect(result.quotes.single.unitPrice, isNull);
    expect(result.quotes.single.total, 30);
    expect(result.quotes.single.delivery, 0);
    expect(result.quotes.single.historical, isTrue);
    expect(result.quotes.single.changed, isTrue);
  });

  test('invalid tokens are rejected before sending a request', () async {
    var calls = 0;
    server.listen((r) {
      calls++;
      r.response.close();
    });
    for (final input in ['', '$token\n', '../$token', 'A' * 42]) {
      await expectLater(
          reader.openLink(input), throwsA(SharedRequestProblem.unavailable));
    }
    expect(calls, 0);
  });

  for (final (code, expected) in [
    (302, SharedRequestProblem.invalidResponse),
    (404, SharedRequestProblem.unavailable),
    (410, SharedRequestProblem.unavailable),
    (429, SharedRequestProblem.busy),
    (503, SharedRequestProblem.invalidResponse),
    (200, SharedRequestProblem.invalidResponse)
  ]) {
    test(
        'status $code neither follows redirects nor exposes the URL in an error',
        () async {
      var calls = 0;
      server.listen((r) async {
        calls++;
        r.response.statusCode = code;
        if (code == 302) {
          r.response.headers
              .set('location', 'http://127.0.0.1:${server.port}/other/$token');
        }
        await r.response.close();
      });
      await expectLater(reader.read(token, page: 1), throwsA(expected));
      expect(calls, 1);
    });
  }
}
