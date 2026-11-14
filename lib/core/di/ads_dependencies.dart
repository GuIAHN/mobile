import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../../features/ads/domain/repositories/ad_repository.dart';
import '../../features/ads/domain/usecases/get_ads_usecase.dart';
import '../../features/ads/domain/usecases/track_ad_click_usecase.dart';
import '../../features/ads/domain/usecases/track_ad_impression_usecase.dart';
import '../../features/ads/data/datasources/ad_remote_datasource.dart';
import '../../features/ads/data/repositories/ad_repository_impl.dart';

final adRemoteDataSourceProvider = Provider<AdRemoteDataSource>((ref) {
  final dioClient = ref.watch(profileDioClientProvider);
  return AdRemoteDataSource(dioClient.dio);
}, dependencies: [profileGenerationProvider, profileDioClientProvider]);

final adRepositoryProvider = Provider<AdRepository>((ref) {
  final remoteDataSource = ref.watch(adRemoteDataSourceProvider);
  return AdRepositoryImpl(remoteDataSource);
}, dependencies: [profileGenerationProvider, adRemoteDataSourceProvider]);

final getAdsUseCaseProvider = Provider<GetAdsUseCase>((ref) {
  final repository = ref.watch(adRepositoryProvider);
  return GetAdsUseCase(repository);
}, dependencies: [profileGenerationProvider, adRepositoryProvider]);

final trackAdImpressionUseCaseProvider =
    Provider<TrackAdImpressionUseCase>((ref) {
  final repository = ref.watch(adRepositoryProvider);
  return TrackAdImpressionUseCase(repository);
}, dependencies: [profileGenerationProvider, adRepositoryProvider]);

final trackAdClickUseCaseProvider = Provider<TrackAdClickUseCase>((ref) {
  final repository = ref.watch(adRepositoryProvider);
  return TrackAdClickUseCase(repository);
}, dependencies: [profileGenerationProvider, adRepositoryProvider]);
