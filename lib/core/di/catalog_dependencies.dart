import '../session/profile_generation_provider.dart';
import '../session/session_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../../shared/catalog/data/datasources/catalog_remote_datasource.dart';
import '../../shared/catalog/data/repositories/catalog_repository_impl.dart';
import '../../shared/catalog/domain/repositories/catalog_repository.dart';
import '../../shared/catalog/domain/usecases/get_category_tree_usecase.dart';
import '../../shared/catalog/domain/usecases/get_specialties_usecase.dart';

final catalogRemoteDataSourceProvider = Provider<CatalogRemoteDataSource>(
    (ref) {
  final client = ref.watch(profileDioClientProvider);
  return CatalogRemoteDataSource(client);
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  final dataSource = ref.watch(catalogRemoteDataSourceProvider);
  return CatalogRepositoryImpl(dataSource);
}, dependencies: [
  profileGenerationProvider,
  catalogRemoteDataSourceProvider,
  sessionGenerationProvider
]);

final getSpecialtiesUseCaseProvider = Provider<GetSpecialtiesUseCase>((ref) {
  final repository = ref.watch(catalogRepositoryProvider);
  return GetSpecialtiesUseCase(repository);
}, dependencies: [
  profileGenerationProvider,
  catalogRepositoryProvider,
  sessionGenerationProvider
]);

final getCategoryTreeUseCaseProvider = Provider<GetCategoryTreeUseCase>((ref) {
  final repository = ref.watch(catalogRepositoryProvider);
  return GetCategoryTreeUseCase(repository);
}, dependencies: [
  profileGenerationProvider,
  catalogRepositoryProvider,
  sessionGenerationProvider
]);
