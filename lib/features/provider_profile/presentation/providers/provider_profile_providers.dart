import '../../../../core/di/provider_profile_dependencies.dart';
export '../../../../core/di/provider_profile_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session_generation_provider.dart';
import '../../../../core/domain/entities/specialty.dart';
import '../../domain/entities/store_catalog.dart';

final storeCatalogProvider =
    FutureProvider.autoDispose<StoreCatalog>((ref) async {
  ref.watch(sessionGenerationProvider);
  final result = await ref.watch(getStoreCatalogUseCaseProvider)();
  return result.fold(
    (failure) => throw failure,
    (catalog) => catalog,
  );
}, dependencies: [
  profileGenerationProvider,
  getStoreCatalogUseCaseProvider,
  sessionGenerationProvider
]);

/// Última selección confirmada por el backend durante esta sesión de perfil.
/// Evita un GET adicional después del PATCH, cuya respuesta ya contiene la
/// lista definitiva de especialidades.
final providerSpecialtiesCacheProvider =
    StateProvider.autoDispose<List<Specialty>?>((ref) {
  ref.watch(sessionGenerationProvider);
  return null;
}, dependencies: [profileGenerationProvider, sessionGenerationProvider]);

final providerSpecialtiesProvider =
    FutureProvider.autoDispose<List<Specialty>>((ref) async {
  ref.watch(sessionGenerationProvider);
  final cached = ref.watch(providerSpecialtiesCacheProvider);
  if (cached != null) return cached;

  final result = await ref.watch(getProviderSpecialtiesUseCaseProvider)();
  return result.fold(
    (failure) => throw failure,
    (specialties) => specialties,
  );
}, dependencies: [
  profileGenerationProvider,
  getProviderSpecialtiesUseCaseProvider,
  providerSpecialtiesCacheProvider,
  sessionGenerationProvider
]);
