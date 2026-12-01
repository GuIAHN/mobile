import '../session/profile_generation_provider.dart';
import '../session/session_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/profile_dio_client_provider.dart';
import '../../features/vehicles/data/datasources/vehicle_remote_datasource.dart';
import '../../features/vehicles/data/repositories/vehicle_repository_impl.dart';
import '../../features/vehicles/domain/repositories/vehicle_repository.dart';
import '../../features/vehicles/domain/usecases/add_car_to_garage_usecase.dart';
import '../../features/vehicles/domain/usecases/get_brand_models_usecase.dart';
import '../../features/vehicles/domain/usecases/get_brands_usecase.dart';
import '../../features/vehicles/domain/usecases/get_user_cars_usecase.dart';
import '../../features/vehicles/domain/usecases/delete_car_usecase.dart';

final vehicleRemoteDataSourceProvider = Provider<VehicleRemoteDataSource>(
    (ref) {
  final client = ref.watch(profileDioClientProvider);
  return VehicleRemoteDataSource(client);
}, dependencies: [
  profileGenerationProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  final dataSource = ref.watch(vehicleRemoteDataSourceProvider);
  return VehicleRepositoryImpl(dataSource);
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRemoteDataSourceProvider
]);

final getBrandsUseCaseProvider = Provider<GetBrandsUseCase>((ref) {
  return GetBrandsUseCase(ref.watch(vehicleRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRepositoryProvider
]);

final getBrandModelsUseCaseProvider = Provider<GetBrandModelsUseCase>((ref) {
  return GetBrandModelsUseCase(ref.watch(vehicleRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRepositoryProvider
]);

final getUserCarsUseCaseProvider = Provider<GetUserCarsUseCase>((ref) {
  return GetUserCarsUseCase(ref.watch(vehicleRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRepositoryProvider
]);

final addCarToGarageUseCaseProvider = Provider<AddCarToGarageUseCase>((ref) {
  return AddCarToGarageUseCase(ref.watch(vehicleRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRepositoryProvider
]);

final deleteCarUseCaseProvider = Provider<DeleteCarUseCase>((ref) {
  return DeleteCarUseCase(ref.watch(vehicleRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  sessionGenerationProvider,
  vehicleRepositoryProvider
]);
