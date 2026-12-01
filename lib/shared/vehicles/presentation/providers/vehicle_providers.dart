import '../../../../core/di/session_dependencies.dart';
import '../../../../core/di/vehicles_dependencies.dart';
export '../../../../core/di/vehicles_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import '../../../../core/session/session_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/session/auth_state.dart';
import '../../../../core/domain/entities/brand.dart';
import '../../../../core/domain/entities/car_model.dart';
import '../../../../core/domain/entities/user_car.dart';

/// Remote data source provider.

/// Repository provider.

// ── Use Case Providers ───────────────────────────────────────────────────────

// ── Presentation State Providers ─────────────────────────────────────────────

/// Provider for the list of brands.
final brandsProvider = FutureProvider.autoDispose<List<Brand>>((ref) async {
  final useCase = ref.watch(getBrandsUseCaseProvider);
  final result = await useCase();
  return result.fold(
    (failure) => throw failure,
    (brands) => brands,
  );
}, dependencies: [
  profileGenerationProvider,
  getBrandsUseCaseProvider,
  sessionGenerationProvider
]);

/// Provider for specific brand models.
final brandModelsProvider = FutureProvider.family
    .autoDispose<List<CarModel>, String>((ref, brandId) async {
  final useCase = ref.watch(getBrandModelsUseCaseProvider);
  final result = await useCase(brandId);
  return result.fold(
    (failure) => throw failure,
    (models) => models,
  );
}, dependencies: [
  profileGenerationProvider,
  getBrandModelsUseCaseProvider,
  sessionGenerationProvider
]);

/// Provider for the list of cars in the user's garage.
final userCarsProvider = FutureProvider.autoDispose<List<UserCar>>((ref) async {
  final authState = ref.watch(sessionStateProvider);

  // Si aún está verificando sesión o no está autenticado, no hacer peticiones prematuras
  if (authState.status == AuthStatus.initial ||
      authState.status == AuthStatus.loading ||
      authState.status == AuthStatus.unauthenticated) {
    return [];
  }

  // Intentamos obtener los carros cacheados del perfil primero
  if (authState.user?.cars != null) {
    return authState.user!.cars!;
  }

  // Fallback: Si no hay carros en caché (ej. se forzó un refresco sin actualizar el authState), hacemos la petición a /me/cars
  final useCase = ref.watch(getUserCarsUseCaseProvider);
  final result = await useCase();
  return result.fold(
    (failure) => throw failure,
    (cars) => cars,
  );
}, dependencies: [
  profileGenerationProvider,
  sessionStateProvider,
  getUserCarsUseCaseProvider,
  sessionGenerationProvider
]);
