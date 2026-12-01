import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/domain/enums/service_type.dart';
import '../entities/home_filters.dart';
import '../entities/provider_search_page.dart';
import '../repositories/home_repository.dart';

class SearchProviderPageUseCase {
  SearchProviderPageUseCase(this.repository);
  final HomeRepository repository;
  Future<Either<Failure, ProviderSearchPage>> call(
          {required ServiceType type,
          required HomeFilters filters,
          int page = 1}) =>
      repository.searchProvidersPage(type: type, filters: filters, page: page);
}
