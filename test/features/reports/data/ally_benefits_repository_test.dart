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

  test('envía solo la versión del documento que recibió el profesional',
      () async {
    final client = _Client();
    final path = ApiEndpoints.acceptAllyInvitation('invite-1');
    final repository = RemoteAllyBenefitsRepository(client);
    when(() =>
        client.get<Map<String, dynamic>>(ApiEndpoints.currentAllyMonth,
            options: any(named: 'options'))).thenAnswer((_) async => Response(
          requestOptions: RequestOptions(path: ApiEndpoints.currentAllyMonth),
          data: {
            'period': '2026-12',
            'refreshAfterSeconds': 60,
            'benefit': null,
            'invitation': {
              'id': 'invite-1',
              'termsVersion': 'v1',
              'text': 'Condiciones'
            }
          },
        ));
    when(() => client.put<Map<String, dynamic>>(path,
            data: any(named: 'data'), options: any(named: 'options')))
        .thenAnswer(
            (_) async => Response(requestOptions: RequestOptions(path: path)));

    final month = await repository.currentMonth();
    expect(month.invitation?.text, 'Condiciones');
    expect(month.benefit, isNull);
    await repository.acceptInvitation(month.invitation!);
    verify(() => client.put<Map<String, dynamic>>(
        'guia-allies/me/invitations/invite-1/accept',
        data: {'termsVersion': 'v1'},
        options: any(named: 'options'))).called(1);
  });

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
