import 'package:dio/dio.dart';
import '../../../../core/network/interceptors/logging_interceptor.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/ally_benefits.dart';

class RemoteAllyBenefitsRepository implements AllyBenefitsRepository {
  final DioClient _client;
  RemoteAllyBenefitsRepository(this._client);

  @override
  Future<void> acceptInvitation(AllyInvitation invitation) async {
    await _client.put<Map<String, dynamic>>(
      ApiEndpoints.acceptAllyInvitation(invitation.id),
      data: {'termsVersion': invitation.termsVersion},
      options: Options(extra: {
        LoggingInterceptor.sensitiveRequest: true,
        LoggingInterceptor.sensitiveResponse: true
      }),
    );
  }

  @override
  Future<CurrentAllyMonth> currentMonth() async {
    final response = await _client.get<Map<String, dynamic>>(
        ApiEndpoints.currentAllyMonth,
        options: Options(extra: {LoggingInterceptor.sensitiveResponse: true}));
    final data = response.data!;
    final invitation = data['invitation'] as Map<String, dynamic>?;
    if (invitation != null &&
        [
          'id',
          'termsVersion',
          'text'
        ].any((key) => (invitation[key] as String?)?.trim().isEmpty ?? true)) {
      throw const FormatException('Invitación de Aliados incompleta.');
    }
    final row = data['benefit'] as Map<String, dynamic>?;
    final seconds = data['refreshAfterSeconds'] as num;
    return CurrentAllyMonth(
        period: data['period'] as String,
        invitation: invitation == null
            ? null
            : AllyInvitation(
                id: invitation['id'] as String,
                termsVersion: invitation['termsVersion'] as String,
                text: invitation['text'] as String,
              ),
        refreshAfter: Duration(
            microseconds: (seconds * Duration.microsecondsPerSecond).floor()),
        benefit: row == null
            ? null
            : AllyBenefit(
                baseUsd: row['baseUsd'] as String,
                rewardUsd: row['rewardUsd'] as String,
                purchases: row['purchases'] as int));
  }
}
