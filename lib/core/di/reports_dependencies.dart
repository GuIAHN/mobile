import '../../features/reports/domain/usecases/get_dashboard_usecases.dart';
import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../session/session_generation_provider.dart';
import '../network/profile_dio_client_provider.dart';
import '../../features/reports/data/datasources/reports_remote_datasource.dart';
import '../../features/reports/data/repositories/reports_repository_impl.dart';
import '../../features/reports/domain/repositories/reports_repository.dart';

final reportsRemoteDataSourceProvider = Provider<ReportsRemoteDataSource>(
    (ref) {
  final dioClient = ref.watch(profileDioClientProvider);
  return ReportsRemoteDataSourceImpl(dioClient);
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  final dataSource = ref.watch(reportsRemoteDataSourceProvider);
  return ReportsRepositoryImpl(dataSource);
}, dependencies: [
  profileGenerationProvider,
  reportsRemoteDataSourceProvider,
  sessionGenerationProvider
]);

final getStoreDashboardUseCaseProvider = Provider(
    (ref) => GetStoreDashboardUseCase(ref.watch(reportsRepositoryProvider)),
    dependencies: [reportsRepositoryProvider]);

final getProviderDashboardUseCaseProvider = Provider(
    (ref) => GetProviderDashboardUseCase(ref.watch(reportsRepositoryProvider)),
    dependencies: [reportsRepositoryProvider]);

final getStoreResponseStatusUseCaseProvider = Provider(
    (ref) =>
        GetStoreResponseStatusUseCase(ref.watch(reportsRepositoryProvider)),
    dependencies: [reportsRepositoryProvider]);

final getStoreBillingBalanceUseCaseProvider = Provider(
    (ref) =>
        GetStoreBillingBalanceUseCase(ref.watch(reportsRepositoryProvider)),
    dependencies: [reportsRepositoryProvider]);
