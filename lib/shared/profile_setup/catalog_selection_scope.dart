import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/domain/entities/brand.dart';
import '../../core/domain/entities/category_node.dart';

typedef CatalogOptionsBuilder<T> = Widget Function(
    BuildContext context, AsyncValue<List<T>> options, VoidCallback onRetry);

/// Lazy UI capabilities: the root supplies data, selectors render it.
/// No feature repositories or providers are visible through this contract.
class CatalogSelectionScope extends InheritedWidget {
  const CatalogSelectionScope({
    super.key,
    required this.categoriesBuilder,
    required this.brandsBuilder,
    required super.child,
  });
  final Widget Function(CatalogOptionsBuilder<CategoryNode>) categoriesBuilder;
  final Widget Function(CatalogOptionsBuilder<Brand>) brandsBuilder;

  static CatalogSelectionScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<CatalogSelectionScope>();
    assert(scope != null,
        'Install ProfileSetupIntegration at the navigation root.');
    return scope!;
  }

  @override
  bool updateShouldNotify(CatalogSelectionScope oldWidget) =>
      oldWidget.categoriesBuilder != categoriesBuilder ||
      oldWidget.brandsBuilder != brandsBuilder;
}
