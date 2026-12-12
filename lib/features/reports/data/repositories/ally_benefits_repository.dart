import 'package:dio/dio.dart';
import '../../../../core/network/interceptors/logging_interceptor.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/ally_benefits.dart';

class RemoteAllyBenefitsRepository implements AllyBenefitsRepository {
  final DioClient _client;
  RemoteAllyBenefitsRepository(this._client);

  @override
  Future<CurrentAllyMonth> currentMonth() async {
    final response = await _client.get<Map<String, dynamic>>(
        ApiEndpoints.currentAllyMonth,
        options: Options(extra: {LoggingInterceptor.sensitiveResponse: true}));
    final data = response.data!;
    final row = data['benefit'] as Map<String, dynamic>?;
    final seconds = data['refreshAfterSeconds'] as num;
    return CurrentAllyMonth(
        period: data['period'] as String,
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
