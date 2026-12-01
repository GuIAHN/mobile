import 'package:guiautomotriz_mobile/features/auth/data/datasources/profiles_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/token_refresh_coordinator.dart';
import 'package:guiautomotriz_mobile/features/auth/data/repositories/profiles_repository_impl.dart';
import 'package:guiautomotriz_mobile/features/auth/domain/entities/store_coverage_config.dart';

class _Client extends Mock implements DioClient {}

class _Credentials extends Mock implements TokenRefreshCoordinator {}

void main() {
  test('adds workshop without shared identity fields or credential rotation',
      () async {
    final client = _Client();
    final credentials = _Credentials();
    when(() =>
            client.post<Map<String, dynamic>>(any(), data: any(named: 'data')))
        .thenAnswer((_) async =>
            Response(requestOptions: RequestOptions(path: ''), data: {
              'active': 'STORE',
              'store': {'id': 's'},
              'workshop': {'id': 'w', 'verified': false}
            }));
    final repo =
        ProfilesRepositoryImpl(ProfilesRemoteDataSource(client, credentials));
    final result = await repo
        .addWorkshop(description: ' Taller ', specialtyIds: ['specialty']);
    expect(result.isRight(), isTrue);
    expect(result.getOrElse(() => throw StateError('failed')).hasBoth, isTrue);
    verify(() =>
        client.post<Map<String, dynamic>>('users/me/profiles/workshop', data: {
          'description': 'Taller',
          'specialtyIds': ['specialty']
        })).called(1);
    verifyZeroInteractions(credentials);
  });
  test('adds store with address, delivery and full coverage only', () async {
    final client = _Client();
    final credentials = _Credentials();
    when(() =>
            client.post<Map<String, dynamic>>(any(), data: any(named: 'data')))
        .thenAnswer((_) async =>
            Response(requestOptions: RequestOptions(path: ''), data: {
              'active': 'WORKSHOP',
              'store': {'id': 's'},
              'workshop': {'id': 'w', 'verified': true}
            }));
    final result = await ProfilesRepositoryImpl(
            ProfilesRemoteDataSource(client, credentials))
        .addStore(
            address: ' Dirección ',
            hasDelivery: true,
            coverage: const StoreCoverageConfig(
                servesAllBrands: false,
                brandIds: ['brand'],
                sparePartsTypes: ['ORIGINAL'],
                subcategoryIds: ['part']));
    expect(result.isRight(), isTrue);
    verify(() =>
        client.post<Map<String, dynamic>>('users/me/profiles/store', data: {
          'address': 'Dirección',
          'hasDelivery': true,
          'coverage': {
            'servesAllBrands': false,
            'brandIds': ['brand'],
            'sparePartsTypes': ['ORIGINAL'],
            'subcategoryIds': ['part']
          }
        })).called(1);
    verifyZeroInteractions(credentials);
  });
}
