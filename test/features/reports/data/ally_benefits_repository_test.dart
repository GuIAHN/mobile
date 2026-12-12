import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/network/api_endpoints.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/interceptors/logging_interceptor.dart';
import 'package:guiautomotriz_mobile/features/reports/data/repositories/ally_benefits_repository.dart';
import 'package:mocktail/mocktail.dart';

class _Client extends Mock implements DioClient {}

void main() {
  setUpAll(() => registerFallbackValue(Options()));

  for (final (seconds, expected) in [
    (10, const Duration(seconds: 10)),
    (0.1234569, const Duration(microseconds: 123456)),
  ]) {
    test('conserva la vigencia de $seconds segundos sin redondear hacia arriba',
        () async {
      final client = _Client();
      when(() =>
          client.get<Map<String, dynamic>>(ApiEndpoints.currentAllyMonth,
              options: any(named: 'options'))).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: ApiEndpoints.currentAllyMonth),
            data: {
              'period': '2026-12',
              'refreshAfterSeconds': seconds,
              'benefit': null
            },
          ));

      final month = await RemoteAllyBenefitsRepository(client).currentMonth();

      expect(month.refreshAfter, expected);
      final options = verify(() => client.get<Map<String, dynamic>>(
          ApiEndpoints.currentAllyMonth,
          options: captureAny(named: 'options'))).captured.single as Options;
      expect(options.extra?[LoggingInterceptor.sensitiveResponse], isTrue);
    });
  }
}
