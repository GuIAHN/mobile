import '../../features/home/domain/usecases/search_provider_page_usecase.dart';
import '../session/profile_generation_provider.dart';
import '../../features/home/domain/usecases/update_search_request_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../session/session_generation_provider.dart';
import '../../features/home/data/datasources/search_remote_datasource.dart';
import '../../features/home/data/datasources/home_remote_datasource.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/data/repositories/search_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/domain/repositories/search_repository.dart';
import '../../features/home/domain/usecases/create_search_request_usecase.dart';
import '../../features/home/domain/usecases/get_home_items_usecase.dart';
import '../../features/home/domain/usecases/get_provider_detail_usecase.dart';
import '../../features/home/domain/usecases/get_top_providers_usecase.dart';
import '../../features/home/domain/usecases/search_providers_usecase.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  final dataSource = ref.watch(searchRemoteDatasourceProvider);
  return SearchRepositoryImpl(dataSource);
}, dependencies: [
  profileGenerationProvider,
  searchRemoteDatasourceProvider,
  sessionGenerationProvider
]);

final createSearchRequestUseCaseProvider = Provider<CreateSearchRequestUseCase>(
    (ref) {
  final repository = ref.watch(searchRepositoryProvider);
  return CreateSearchRequestUseCase(repository);
}, dependencies: [
  profileGenerationProvider,
  searchRepositoryProvider,
  sessionGenerationProvider
]);

final updateSearchRequestUseCaseProvider = Provider<UpdateSearchRequestUseCase>(
    (ref) => UpdateSearchRequestUseCase(ref.watch(searchRepositoryProvider)),
    dependencies: [
      profileGenerationProvider,
      searchRepositoryProvider,
      sessionGenerationProvider
    ]);

final searchRemoteDatasourceProvider = Provider<SearchRemoteDatasource>((ref) {
  final client = ref.watch(profileDioClientProvider);
  return SearchRemoteDatasourceImpl(client);
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final homeRemoteDatasourceProvider = Provider<HomeRemoteDatasource>((ref) {
  return HomeRemoteDatasource(ref.watch(profileDioClientProvider));
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepositoryImpl(
    ref.watch(searchRemoteDatasourceProvider),
    ref.watch(homeRemoteDatasourceProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  homeRemoteDatasourceProvider,
  searchRemoteDatasourceProvider,
  sessionGenerationProvider
]);

final getHomeItemsUseCaseProvider = Provider<GetHomeItemsUseCase>((ref) {
  return GetHomeItemsUseCase(ref.watch(homeRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  homeRepositoryProvider,
  sessionGenerationProvider
]);

final getTopProvidersUseCaseProvider = Provider<GetTopProvidersUseCase>((ref) {
  return GetTopProvidersUseCase(ref.watch(homeRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  homeRepositoryProvider,
  sessionGenerationProvider
]);

final searchProvidersUseCaseProvider = Provider<SearchProvidersUseCase>((ref) {
  return SearchProvidersUseCase(ref.watch(homeRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  homeRepositoryProvider,
  sessionGenerationProvider
]);

final getProviderDetailUseCaseProvider = Provider<GetProviderDetailUseCase>(
    (ref) {
  return GetProviderDetailUseCase(ref.watch(homeRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  homeRepositoryProvider,
  sessionGenerationProvider
]);

final searchProviderPageUseCaseProvider = Provider(
    (ref) => SearchProviderPageUseCase(ref.watch(homeRepositoryProvider)),
    dependencies: [homeRepositoryProvider]);
