import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/error/failures.dart';
import 'store_coverage_config.dart';

class SecondProfileDraft {
  SecondProfileDraft(
      {required this.target,
      this.description = '',
      List<String> specialtyIds = const [],
      this.address = '',
      this.hasDelivery = false,
      StoreCoverageConfig? coverage})
      : specialtyIds = List.unmodifiable(specialtyIds),
        coverage = coverage == null
            ? null
            : StoreCoverageConfig(
                servesAllBrands: coverage.servesAllBrands,
                brandIds: List.unmodifiable(coverage.brandIds),
                sparePartsTypes: List.unmodifiable(coverage.sparePartsTypes),
                subcategoryIds: List.unmodifiable(coverage.subcategoryIds),
              );
  final UserRole target;
  final String description;
  final List<String> specialtyIds;
  final String address;
  final bool hasDelivery;
  final StoreCoverageConfig? coverage;
  static const maxDescriptionLength = 2000;
  static const maxSpecialties = 50;
  static const maxAddressLength = 500;
  Failure? get validationFailure {
    if (target.isWorkshop) {
      if (description.trim().length <= maxDescriptionLength &&
          specialtyIds.length <= maxSpecialties &&
          specialtyIds.toSet().length == specialtyIds.length) {
        return null;
      }
    } else if (target.isStore) {
      final config = coverage;
      if (address.trim().isNotEmpty &&
          address.trim().length <= maxAddressLength &&
          config != null &&
          config.subcategoryIds.isNotEmpty &&
          config.subcategoryIds.length <= 1500 &&
          config.subcategoryIds.toSet().length ==
              config.subcategoryIds.length &&
          config.sparePartsTypes.isNotEmpty &&
          config.sparePartsTypes.toSet().length ==
              config.sparePartsTypes.length &&
          config.sparePartsTypes.every(
              const ['ORIGINAL', 'PERFORMANCE', 'GENERIC', 'USED'].contains) &&
          (config.servesAllBrands ||
              (config.brandIds.isNotEmpty &&
                  config.brandIds.length <= 200 &&
                  config.brandIds.toSet().length == config.brandIds.length))) {
        return null;
      }
    }
    return const ValidationFailure(
        message: 'Revisa los datos del perfil antes de continuar.');
  }
}
