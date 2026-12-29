import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../session/session_generation_provider.dart';
import '../../features/provider_profile/data/datasources/provider_profile_remote_datasource.dart';
import '../../features/provider_profile/data/repositories/provider_profile_repository_impl.dart';
import '../../features/provider_profile/domain/repositories/provider_profile_repository.dart';
import '../../features/provider_profile/domain/usecases/get_appointment_contact_usecase.dart';
import '../../features/provider_profile/domain/usecases/get_provider_specialties_usecase.dart';
import '../../features/provider_profile/domain/usecases/get_store_catalog_usecase.dart';
import '../../features/provider_profile/domain/usecases/update_provider_specialties_usecase.dart';

final providerProfileRemoteDataSourceProvider =
    Provider<ProviderProfileRemoteDataSource>((ref) {
  return ProviderProfileRemoteDataSource(ref.watch(profileDioClientProvider));
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final providerProfileRepositoryProvider = Provider<ProviderProfileRepository>(
    (ref) => ProviderProfileRepositoryImpl(
          ref.watch(providerProfileRemoteDataSourceProvider),
        ),
    dependencies: [
      profileGenerationProvider,
      providerProfileRemoteDataSourceProvider,
      sessionGenerationProvider
    ]);

final getAppointmentContactUseCaseProvider =
    Provider<GetAppointmentContactUseCase>((ref) {
  return GetAppointmentContactUseCase(
    ref.watch(providerProfileRepositoryProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  providerProfileRepositoryProvider,
  sessionGenerationProvider
]);

final getProviderSpecialtiesUseCaseProvider =
    Provider<GetProviderSpecialtiesUseCase>((ref) {
  return GetProviderSpecialtiesUseCase(
    ref.watch(providerProfileRepositoryProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  providerProfileRepositoryProvider,
  sessionGenerationProvider
]);

final updateProviderSpecialtiesUseCaseProvider =
    Provider<UpdateProviderSpecialtiesUseCase>((ref) {
  return UpdateProviderSpecialtiesUseCase(
    ref.watch(providerProfileRepositoryProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  providerProfileRepositoryProvider,
  sessionGenerationProvider
]);

final getStoreCatalogUseCaseProvider = Provider<GetStoreCatalogUseCase>((ref) {
  return GetStoreCatalogUseCase(ref.watch(providerProfileRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  providerProfileRepositoryProvider,
  sessionGenerationProvider
]);
