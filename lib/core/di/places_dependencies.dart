import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import '../../shared/location/data/datasources/places_remote_datasource.dart';
import '../../shared/location/data/repositories/places_repository_impl.dart';
import '../../shared/location/domain/repositories/places_repository.dart';
import '../../shared/location/domain/usecases/search_places_usecase.dart';

final placesRemoteDataSourceProvider = Provider<PlacesRemoteDataSource>((ref) {
  return PlacesRemoteDataSource(ref.watch(dioClientProvider));
});

final placesRepositoryProvider = Provider<PlacesRepository>((ref) {
  return PlacesRepositoryImpl(ref.watch(placesRemoteDataSourceProvider));
});

final searchPlacesUseCaseProvider = Provider<SearchPlacesUseCase>((ref) {
  return SearchPlacesUseCase(ref.watch(placesRepositoryProvider));
});
