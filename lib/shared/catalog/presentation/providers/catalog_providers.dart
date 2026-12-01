import '../../../../core/di/catalog_dependencies.dart';
export '../../../../core/di/catalog_dependencies.dart';
import '../../../../core/session/profile_generation_provider.dart';
import '../../../../core/session/session_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/category_node.dart';
import '../../domain/entities/specialty.dart';

/// Provider for the remote catalog datasource.

/// Provider for the catalog repository.

/// Provider for the GetSpecialtiesUseCase.

/// Provider for the GetCategoryTreeUseCase.

/// Provider exposing specialties fetched from the backend.
final specialtiesProvider =
    FutureProvider.autoDispose<List<Specialty>>((ref) async {
  final useCase = ref.watch(getSpecialtiesUseCaseProvider);
  final result = await useCase();
  return result.fold(
    (failure) => throw failure,
    (specialties) => specialties,
  );
}, dependencies: [
  profileGenerationProvider,
  getSpecialtiesUseCaseProvider,
  sessionGenerationProvider
]);

/// Provider for the full category tree (roots + all nested subcategories).
///
/// NOT autoDispose — the tree stays alive in memory during the session
/// so every search is local with zero network overhead.
final categoryTreeProvider = FutureProvider<List<CategoryNode>>((ref) async {
  final useCase = ref.watch(getCategoryTreeUseCaseProvider);
  final result = await useCase();
  return result.fold(
    (failure) => throw failure,
    (tree) => tree,
  );
}, dependencies: [
  profileGenerationProvider,
  getCategoryTreeUseCaseProvider,
  sessionGenerationProvider
]);
