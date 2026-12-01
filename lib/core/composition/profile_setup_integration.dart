import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/profile_setup/profile_setup_scope.dart';
import '../../shared/catalog/presentation/providers/catalog_providers.dart';
import '../domain/entities/category.dart';
import '../domain/entities/category_node.dart';
import '../../shared/vehicles/presentation/providers/vehicle_providers.dart';
import '../../features/auth/presentation/widgets/workshop_specialties_step.dart';
import '../../shared/profile_setup/widgets/store_catalog_step.dart';
import '../../shared/profile_setup/widgets/store_summary_step.dart';
import '../../shared/profile_setup/store_catalog_selection.dart';
import '../../shared/profile_setup/catalog_selection_scope.dart';
import '../utils/async_error_listener.dart';

/// The navigation root composes catalog/vehicle capabilities. Auth consumes
/// only ProfileSetupScope; the shared contract imports no features.
class ProfileSetupIntegration extends StatelessWidget {
  const ProfileSetupIntegration({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => CatalogSelectionScope(
      categoriesBuilder: (builder) => Consumer(
          builder: (context, ref, _) => builder(
              context,
              ref.watch(categoryTreeProvider),
              () => ref.invalidate(categoryTreeProvider))),
      brandsBuilder: (builder) => Consumer(builder: (context, ref, _) {
            ref.listenAsyncError(brandsProvider, context);
            return builder(context, ref.watch(brandsProvider),
                () => ref.invalidate(brandsProvider));
          }),
      child: ProfileSetupScope(
          specialtiesEditor: (selected, changed) =>
              _SpecialtiesEditor(selected: selected, changed: changed),
          coverageEditor: (selected, changed) =>
              _CoverageEditor(selected: selected, changed: changed),
          child: child));
}

class _SpecialtiesEditor extends ConsumerWidget {
  const _SpecialtiesEditor({required this.selected, required this.changed});
  final Set<String> selected;
  final ValueChanged<Set<String>> changed;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(specialtiesProvider);
    return WorkshopSpecialtiesStep(
        cardTitle: 'Especialidades',
        cardDescription:
            'Selecciona los servicios que ofreces. Puedes completarlos después.',
        selectedSpecialtyIds: selected,
        specialties: options.valueOrNull ?? [],
        isLoading: options.isLoading,
        loadError: options.error,
        onRetry: () => ref.invalidate(specialtiesProvider),
        onSpecialtyToggled: (id) {
          final next = Set<String>.of(selected);
          if (!next.remove(id) && next.length < 50) next.add(id);
          changed(Set.unmodifiable(next));
        });
  }
}

class _CoverageEditor extends ConsumerWidget {
  const _CoverageEditor({required this.selected, required this.changed});
  final ProfileCoverageSelection selected;
  final ValueChanged<ProfileCoverageSelection> changed;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roots = ref.watch(categoryTreeProvider).valueOrNull ?? [];
    final brands = ref.watch(brandsProvider).valueOrNull ?? [];
    final lines = <LineaCatalogo>[];
    void visit(CategoryNode node, CategoryNode root) {
      if (selected.subcategoryIds.contains(node.id)) {
        lines.add(LineaCatalogo(
            category:
                Category(id: node.id, name: node.name, parentId: node.parentId),
            parentCategory: Category(id: root.id, name: root.name),
            brands: brands
                .where((brand) => selected.brandIds.contains(brand.id))
                .toSet(),
            sparePartsTypes: Set.of(selected.partTypes)));
      }
      for (final child in node.children) {
        visit(child, root);
      }
    }

    for (final root in roots) {
      visit(root, root);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StoreCatalogStep(
          catalogo: lines,
          onSubcategoryToggled: (_, category) {
            final ids = Set<String>.of(selected.subcategoryIds);
            if (!ids.remove(category.id)) ids.add(category.id);
            changed(ProfileCoverageSelection(
                subcategoryIds: Set.unmodifiable(ids),
                brandIds: selected.brandIds,
                partTypes: selected.partTypes,
                allBrands: selected.allBrands));
          }),
      if (lines.isNotEmpty) ...[
        const SizedBox(height: 20),
        StoreSummaryStep(
            catalogo: lines,
            servesAllBrands: selected.allBrands,
            onChanged: (brands, types, all) => changed(ProfileCoverageSelection(
                subcategoryIds: selected.subcategoryIds,
                brandIds: Set.unmodifiable(brands.map((brand) => brand.id)),
                partTypes: Set.unmodifiable(types),
                allBrands: all))),
      ],
    ]);
  }
}
