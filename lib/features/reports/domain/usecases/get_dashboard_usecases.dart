import '../entities/store_dashboard.dart';
import '../repositories/reports_repository.dart';

class GetStoreDashboardUseCase {
  GetStoreDashboardUseCase(this.repository);
  final ReportsRepository repository;
  Future<DashboardResponse> call({String? from, String? to}) =>
      repository.getStoreDashboard(from: from, to: to);
}

class GetProviderDashboardUseCase {
  GetProviderDashboardUseCase(this.repository);
  final ReportsRepository repository;
  Future<DashboardResponse> call({String? from, String? to}) =>
      repository.getProviderDashboard(from: from, to: to);
}

class GetStoreResponseStatusUseCase {
  GetStoreResponseStatusUseCase(this.repository);
  final ReportsRepository repository;
  Future<StoreResponseStatus> call() => repository.getStoreResponseStatus();
}
